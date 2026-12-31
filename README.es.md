# prodrafts2pdf

**Convierte notas de [Pro Drafts](https://prodrafts.app) a PDF vectorial y SVG, conservando los nombres y la estructura de carpetas que tienes en la aplicación.**

[English](README.md)

Pro Drafts guarda cada nota como un paquete opaco `UUID.prodrafts` (o, si exportas por WebDAV, un paquete con el nombre del documento). `prodrafts2pdf` lee ese paquete y reconstruye la nota como un archivo estándar: los trazos del Apple Pencil se convierten en rutas vectoriales reales (zoom infinito, editables en Illustrator, Affinity o Inkscape), el PDF de fondo original se mantiene intacto y el resultado se guarda en el mismo árbol de carpetas y con el mismo nombre que ves en la aplicación.

> **Proyecto no oficial.** No está afiliado ni respaldado por Pro Drafts ni por su desarrollador. El formato `.prodrafts` no está documentado y se ha obtenido mediante ingeniería inversa a partir de notas reales, por lo que una futura actualización de la app podría romper la compatibilidad. La herramienta nunca modifica tus notas originales, pero mantén tus propias copias de seguridad de todos modos.

## Contenido

* [Características](#características)
* [Requisitos](#requisitos)
* [Instalación](#instalación)
* [Formas de obtener tus notas](#formas-de-obtener-tus-notas)
* [Inicio rápido](#inicio-rápido)
* [¿Dónde están mis notas?](#dónde-están-mis-notas)
* [Referencia de línea de comandos](#referencia-de-línea-de-comandos)
* [Exportación programada y sincronización con Google Drive](#exportación-programada-y-sincronización-con-google-drive)
* [Cómo funciona](#cómo-funciona)
* [Contenido soportado](#contenido-soportado)
* [Compatibilidad de plataformas](#compatibilidad-de-plataformas)
* [Limitaciones](#limitaciones)
* [Solución de problemas](#solución-de-problemas)
* [Contribuciones](#contribuciones)
* [Licencia](#licencia)

## Características

* **Salida vectorial.** Los trazos, formas y textos son objetos vectoriales, no imágenes. Los PDF mantienen el PDF de fondo original de cada página.
* **Dos formatos de salida, elegidos según la nota.** Las notas con páginas de fondo se convierten a **PDF**. Las notas en lienzo infinito (el formato antiguo de Pro Drafts) se convierten a **SVG**.
* **Una nota suelta o toda la biblioteca.** Pásale un paquete `.prodrafts`, un `.zip` exportado o la carpeta que contiene todas tus notas.
* **Nombres y carpetas reales.** Resuelve el UUID de cada nota consultando la base de datos de la biblioteca de Pro Drafts y recrea el árbol de carpetas (`Asignatura A/Ejercicios/Tema 1 - Ejercicios.pdf`) dentro del directorio de salida.
* **Funciona también con exportaciones WebDAV.** Las notas exportadas por WebDAV llevan el nombre del documento y no tienen UUID en el nombre de archivo, pero incluyen un `prodrafts-backup.json` con el UUID, el nombre y las carpetas. El script lo lee, reconstruyendo el árbol incluso sin la base de datos de la biblioteca.
* **Solo lectura sobre tus datos.** Tus notas de iCloud únicamente se leen. La base de datos de la biblioteca se copia a un directorio temporal antes de consultarse.
* **Exportaciones incrementales.** Una huella digital (fingerprint) del contenido por cada nota permite omitir en ejecuciones posteriores aquellas que no hayan cambiado.
* **Ejecuciones por lotes seguras.** Una nota dañada no detiene el proceso, los nombres duplicados nunca se sobrescriben entre sí y el directorio de salida nunca puede estar dentro de la carpeta de origen.
* **Renderizado fiel.** Trazos de grosor variable, subrayadores translúcidos, trazos borrados y movidos, imágenes (incluido HEIC), cuadros de texto RTF con tablas, formas y líneas, tarjetas de enlaces y páginas de papel oscuro.
* **Réplica opcional en Google Drive.** [`sync.sh`](#exportación-programada-y-sincronización-con-google-drive) exporta de forma programada y sincroniza el resultado con rclone.
* **Pocas dependencias.** Tres paquetes instalables de Python puro; todo lo demás forma parte de la biblioteca estándar.

## Requisitos

### Python

Python **3.8 o superior** (desarrollado y probado en 3.12).

### Paquetes de Python (obligatorios)

| Paquete | Mínimo | Uso |
| ----- | ----- | ----- |
| [`reportlab`](https://pypi.org/project/reportlab/) | 4.0 | Dibujar la capa vectorial y escribir las páginas PDF |
| [`pypdf`](https://pypi.org/project/pypdf/) | 4.0 | Leer los PDF de fondo y fusionarlos bajo la capa vectorial |
| [`pillow`](https://pypi.org/project/pillow/) | 10.0 | Cargar y convertir imágenes incrustadas |

Probado con reportlab 4.4, pypdf 5.9 y Pillow 12.1. Todo lo demás que importa el script forma parte de la biblioteca estándar de Python (`sqlite3`, `plistlib`, `zipfile`, `hashlib`, `json`, ...).

### Opcionales

| Qué | Para qué | Cómo instalar |
| ----- | ----- | ----- |
| [`pillow-heif`](https://pypi.org/project/pillow-heif/) | Decodificar fotos HEIC (imágenes de iPhone) incrustadas en notas | `python -m pip install pillow-heif` |
| `pdftoppm` (Poppler) | Detectar papel oscuro en PDF de fondo escaneados que no tienen relleno de página. Sin él, ese caso concreto se trata como papel claro | macOS: `brew install poppler` · Debian/Ubuntu: `sudo apt install poppler-utils` · Windows: [Compilaciones de Poppler](https://github.com/oschwartz10612/poppler-windows) en `PATH` |

Si `pillow-heif` no está instalado, las imágenes HEIC se convierten con la primera herramienta del sistema disponible: `sips` (macOS, integrada), `heif-convert` (`libheif-examples` en Linux), ImageMagick (`magick` / `convert`) o `ffmpeg`. Si no se encuentra ninguna, esa imagen se omite con un aviso y el resto de la nota se exporta igualmente.

## Instalación

```sh
git clone https://github.com/lluis6/prodrafts2pdf.git
cd prodrafts2pdf

python3 -m venv .venv
source .venv/bin/activate            # Windows (PowerShell): .venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt

# opcional: soporte HEIC
python -m pip install pillow-heif
```

> No copies un entorno virtual (`venv`) entre máquinas. Un `venv` guarda rutas absolutas y paquetes compilados específicos de la plataforma (por ejemplo Pillow), por lo que no funcionará en otro sistema operativo, arquitectura o incluso en otra ruta. Comparte `requirements.txt` y deja que cada máquina cree su propio entorno, como se indica arriba.

En macOS/Linux puedes darle permisos de ejecución al script y ejecutarlo directamente:

```sh
chmod +x prodrafts2pdf.py
./prodrafts2pdf.py --help
```

El *shebang* utiliza el `python3` de tu `PATH`, así que activa primero el entorno virtual o no encontrará los paquetes. Si falta alguna dependencia, el script avisa una sola vez con el comando exacto de instalación para el intérprete bajo el que se ejecuta, en lugar de fallar nota por nota.

## Formas de obtener tus notas

Hay dos maneras de alimentar `prodrafts2pdf`. El script y el resultado son los mismos; lo que cambia es de dónde salen las notas y de dónde se leen sus nombres y carpetas. Elige la que mejor se adapte a tu configuración.

|  | A. Directorio de iCloud (macOS) | B. Exportaciones programadas por WebDAV |
| ----- | ----- | ----- |
| Dónde viven las notas | La carpeta que macOS publica para la app sincronizada con iCloud | Un servidor WebDAV al que Pro Drafts exporta de forma programada: local (NAS, servidor doméstico, contenedor) o en la nube |
| Nombres de archivo | `<UUID>.prodrafts` | `<nombre del documento>.prodrafts` (un zip) |
| Nombres y carpetas vienen de | La base de datos de biblioteca de Pro Drafts (`MainDrawBoardFile.sqlite`) | `prodrafts-backup.json` dentro de cada nota (o la base de datos, si la tienes) |
| Necesita un Mac | Sí, con sesión iniciada en la misma cuenta de iCloud | No: cualquier máquina que pueda leer los archivos exportados |
| Ideal cuando | Tienes un Mac sincronizando continuamente | Quieres un flujo en servidor o nube, o no tienes un Mac para ejecutar el script |

### Método A: Directorio de iCloud en macOS

Con la sincronización de iCloud activada, macOS publica cada nota como un paquete `<UUID>.prodrafts` en `~/Library/Mobile Documents/iCloud~draft/Documents`. Apunta el script a esa carpeta; leerá las notas en su sitio (solo lectura) y tomará los nombres y carpetas de la base de datos que Pro Drafts guarda en ese mismo Mac.

```sh
python3 prodrafts2pdf.py "$HOME/Library/Mobile Documents/iCloud~draft/Documents" --out-dir "$HOME/PDFs"
```

Ejecútalo a mano o prográmalo en el Mac (`launchd` o `cron`). El terminal o el planificador necesita Acceso Total al Disco (Full Disk Access) y las notas deben estar descargadas por completo desde iCloud. Más detalles en [¿Dónde están mis notas?](#dónde-están-mis-notas).

### Método B: Exportaciones programadas por WebDAV

Configura Pro Drafts para que exporte tus notas a una ubicación WebDAV de forma programada. El destino puede ser un servidor en tu red local o un servicio en la nube compatible con WebDAV. Cada exportación es un archivo zip con el nombre del documento que contiene un `prodrafts-backup.json` con el UUID, el nombre y las carpetas, por lo que no hace falta base de datos.

Ejecuta el script en cualquier máquina que vea los archivos exportados como una carpeta normal: el propio servidor, un recurso WebDAV montado o una carpeta sincronizada desde la nube.

```sh
python3 prodrafts2pdf.py /ruta/carpeta/webdav --out-dir /ruta/PDFs -r
```

Después prográmalo (por ejemplo con una entrada en `cron` o un temporizador de `systemd` poco después de la exportación de Pro Drafts). Gracias a la huella incremental, las notas que no hayan cambiado desde la última ejecución se omiten. Detalles en [Exportaciones WebDAV](#exportaciones-webdav).
En Linux, [`sync.sh`](#exportación-programada-y-sincronización-con-google-drive) hace esto y además sube el resultado a Google Drive.

### Consejos para ambos métodos

* Usa **un solo origen por cada `--out-dir`**. No alimentes la misma carpeta de salida desde el directorio de iCloud y desde una exportación WebDAV a la vez.
* El directorio de salida debe estar fuera de la carpeta de origen.
* Para combinar ambos orígenes, usa dos carpetas de salida separadas.

## Inicio rápido

Convertir una nota exportada eligiendo tú mismo el archivo de salida:

```sh
python3 prodrafts2pdf.py nota_prodrafts.zip nota.pdf
```

Convertir una nota dejando que la biblioteca decida el nombre y las carpetas:

```sh
python3 prodrafts2pdf.py 11111111-2222-4333-8444-555555555555_prodrafts.zip --out-dir ~/Desktop/PDFs
# -> ~/Desktop/PDFs/Asignatura A/Ejercicios/Tema 1 - Ejercicios.pdf
```

Exportar **todas** tus notas de una vez (macOS, notas sincronizadas mediante iCloud):

```sh
python3 prodrafts2pdf.py "$HOME/Library/Mobile Documents/iCloud~draft/Documents" --out-dir "$HOME/Desktop/PDFs"
```

Consulta [¿Dónde están mis notas?](#dónde-están-mis-notas) para saber cómo localizar esa carpeta y qué cambiar si la tuya es distinta.

Ejemplo del resultado:

```
PDFs/
├── .prodrafts2pdf.json            # huellas digitales para ejecuciones incrementales
├── Asignatura A/
│   ├── Esquema.svg                # nota en lienzo infinito -> SVG
│   └── Ejercicios/
│       └── Tema 1 - Ejercicios.pdf
├── Asignatura B/
│   └── Prácticas/Práctica 1/Práctica 1 - Previa.pdf
└── _sin_biblioteca/               # notas sin nombre ni en la BD ni en prodrafts-backup.json
    └── 99999999-8888-4777-8666-555555555555.pdf
```

Convertir una carpeta de notas exportadas por WebDAV (archivos con el nombre del documento, sin UUID):

```sh
python3 prodrafts2pdf.py ~/webdav-export --out-dir ~/Desktop/PDFs
# Apuntes A.prodrafts        -> ~/Desktop/PDFs/Carpeta A/Apuntes A.svg
# Tema 2 - Resumen.prodrafts -> ~/Desktop/PDFs/Asignatura B/Tema 2 - Resumen.pdf
```

> El UUID de la nota se lee del nombre del archivo o carpeta (`<UUID>.prodrafts`, `<UUID>_prodrafts.zip`) o, cuando no lo lleva (exportación WebDAV), del `prodrafts-backup.json` interior. No renombres notas con UUID antes de convertirlas.

## ¿Dónde están mis notas?

La ruta que pasas como `SRC` para exportarlo todo es la carpeta que contiene un paquete por nota: `<UUID>.prodrafts` (iCloud / exportación normal) o `<nombre del documento>.prodrafts` (exportación WebDAV, ver [más abajo](#exportaciones-webdav)).

**macOS con sincronización de iCloud (el caso habitual):**

```
~/Library/Mobile Documents/iCloud~draft/Documents
```

Contiene entradas como `AAAAAAAA-BBBB-4CCC-8DDD-EEEEEEEEEEEE.prodrafts`, una por nota. Para comprobarlo, abre el Terminal y ejecuta:

```sh
ls "$HOME/Library/Mobile Documents/iCloud~draft/Documents" | head
```

o, en el Finder, pulsa `Mayús + Cmd + G` y pega la ruta. Después expórtalo todo:

```sh
python3 prodrafts2pdf.py "$HOME/Library/Mobile Documents/iCloud~draft/Documents" --out-dir "$HOME/Desktop/PDFs"
```

Notas:

* Mantén la ruta **entre comillas dobles**: `Mobile Documents` contiene un espacio. Usa `"$HOME/..."` en lugar de `~/...`, ya que `~` no se expande dentro de comillas.
* Elige un `--out-dir` **fuera** de esa carpeta (el script se negará si está dentro), como `~/Desktop/PDFs`.
* Si algunas notas no están descargadas del todo desde iCloud, pueden aparecer como fallos. Abre la carpeta en el Finder, deja que iCloud termine de descargarlas y vuelve a ejecutar el comando; las notas ya exportadas se omitirán.
* Si tus notas están en otro sitio (una copia en otro disco, exportaciones de otro dispositivo), pasa esa carpeta en su lugar. Cualquier carpeta que contenga directamente paquetes `.prodrafts` o archivos `.zip` funcionará.

**Base de datos de la biblioteca** (nombres y carpetas), usada automáticamente en macOS:

```
~/Library/Containers/emmo.prodrafts/Data/Library/Application Support/Prodrafts/MainDrawBoardFile.sqlite
```

En otro ordenador, copia ese archivo (junto con sus acompañantes `-wal` y `-shm`) y añade `--db /ruta/a/MainDrawBoardFile.sqlite`.

### Exportaciones WebDAV

Pro Drafts también permite exportar notas por WebDAV. Estos archivos difieren de la exportación normal:

|  | Exportación normal / iCloud | Exportación WebDAV |
| ----- | ----- | ----- |
| Nombre de archivo | `<UUID>.prodrafts` o `<UUID>.prodrafts.zip` | El nombre del documento, p. ej. `Tema 2 - Resumen.prodrafts` |
| Formato | Carpeta o `.zip` | Un archivo zip con extensión `.prodrafts` |
| Archivo extra interior | ninguno | `prodrafts-backup.json` |
| Nombres y carpetas vienen de | Base de datos de biblioteca | Base de datos si la nota está en ella; si no, `prodrafts-backup.json` |

`prodrafts-backup.json` tiene este aspecto (se omite la entrada `files`, que contiene el tamaño y SHA-256 de cada archivo):

```json
{"format": "com.emmo.prodrafts.document-backup", "version": 1,
 "uuid": "1B2C3D4E-5F60-4A7B-8C9D-0E1F2A3B4C5D", "name": "Tema 2 - Resumen",
 "folders": ["Asignatura B"], "noteType": 2,
 "createdAt": "2026-11-25T17:45:07Z", "modifiedAt": 1793634905.853619}
```

El uso es el mismo que antes: pasa la carpeta (usa `-r` si WebDAV dejó subcarpetas) o un archivo suelto. No hace falta `--db` salvo que quieras los nombres actuales de tu biblioteca (por ejemplo, si renombraste una nota después de exportarla).

## Referencia de línea de comandos

```
prodrafts2pdf.py SRC [OUT] [--out-dir DIR] [--db FILE] [--force] [--skip-existing]
                     [--width F] [--canvas-scale F] [--hide-masked] [--no-ocr] [-r]
```

| Argumento | Descripción |
| ----- | ----- |
| `SRC` | Una carpeta o archivo `.prodrafts`, un `.zip` exportado o una carpeta que contenga varios de ellos (modo por lotes). Añade `-r` / `--recursive` para buscar también en subcarpetas. |
| `OUT` | Archivo de salida (`.pdf`, o `.svg` para notas de lienzo infinito). Si se omite, el nombre y las carpetas vienen de la biblioteca. Siempre exporta. No se permite en modo por lotes (usa `--out-dir`). |
| `--out-dir DIR` | Raíz del árbol generado cuando se omite `OUT`. Por defecto es el directorio actual. En modo por lotes no puede estar dentro de `SRC` ni contenerlo. |
| `--db FILE` | Base de datos de la biblioteca de Pro Drafts (`MainDrawBoardFile.sqlite`). Por defecto usa la ruta del contenedor de la app en macOS. |
| `--force` | Reexporta incluso si la nota no ha cambiado. |
| `--skip-existing` | Modo por lotes: omite cualquier nota cuyo archivo de salida ya exista, haya cambiado o no. |
| `--width F` | Fuerza el factor de grosor sobre el tamaño guardado por punto. Por defecto se calibra por tinta desde el propio archivo (el `renderBounds` de cada trazo), con el factor genérico anterior de respaldo si la nota tiene pocos trazos. |
| `--canvas-scale F` | Escala de lienzo a página (por defecto `0.5`). |
| `--hide-masked` | Oculta por completo cualquier trazo que tenga un rango de edición, en lugar de eliminar solo los segmentos borrados. |
| `--no-ocr` | No añadir la capa de texto invisible del OCR de la nota (`search/`), que hace el PDF buscable. |

## Exportación programada y sincronización con Google Drive

`sync.sh` es un script auxiliar opcional para servidores Linux. Convierte tus notas, replica los archivos exportados en Google Drive mediante [rclone](https://rclone.org) y limpia los archivos residuales `paper.prodrafts` y `paper.pdf` del directorio de respaldo. Solo lo necesitas para este flujo; `prodrafts2pdf.py` funciona de forma independiente.

```
 ORIGEN (INPUT_DIR) ──► prodrafts2pdf.py ──► OUTPUT_DIR ──► rclone sync ──► Drive (GDRIVE_DEST)
                              │                                  │
                          export.log                         gdrive.log

 CLEANUP_DIR ──► borrar paper.prodrafts / paper.pdf ──► cleanup.log
```

> **Aviso:** `rclone sync` hace que el destino sea idéntico a `OUTPUT_DIR`. Los archivos en el destino que no existan en `OUTPUT_DIR` se **eliminarán**. Usa una carpeta de Drive dedicada exclusivamente a esta exportación.

### Archivos

| Archivo | En Git | Propósito |
| ----- | ----- | ----- |
| `sync.sh` | Sí | Ejecuta la exportación, sincroniza con Drive y limpia los archivos residuales |
| `.env.example` | Sí | Plantilla de configuración con valores de ejemplo |
| `.env` | **No** | Tu propia configuración |
| `.gitignore` | Sí | Mantiene `.env`, `.venv/`, logs y `__pycache__/` fuera de Git |
| `export.log`, `gdrive.log`, `cleanup.log` | No | Se crean al ejecutarse el script |

### Requisitos adicionales

* Bash 4.2 o superior (la versión incluida en macOS, 3.2, es demasiado antigua)
* `flock` (paquete `util-linux`), usado al programar con cron
* `rclone` con un remoto de Google Drive configurado
* El entorno virtual descrito en [Instalación](#instalación)

### 1. Configurar rclone

Instala rclone siguiendo su [guía de instalación](https://rclone.org/install/) y crea un remoto con el mismo usuario que ejecutará el script:

```sh
rclone config          # nuevo remoto, por ejemplo "gdrive", de tipo "drive"
rclone lsd gdrive:     # comprueba que funciona
```

* Usa [tu propio Client ID de Google](https://rclone.org/drive/#making-your-own-client-id). El compartido de rclone se retira durante 2026.
* Publica la aplicación OAuth en Google Cloud. Mientras permanezca en modo *Testing* (Pruebas), la autorización caduca a los 7 días y las tareas programadas empezarán a fallar.
* En un servidor sin navegador, consulta la [configuración remota de rclone](https://rclone.org/remote_setup/).
* `rclone.conf` guarda el token de acceso. Mantenlo privado y nunca lo subas a Git.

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

| Variable | Obligatoria | Por defecto | Descripción |
| ----- | ----- | ----- | ----- |
| `INPUT_DIR` | Sí | | Carpeta con las notas a convertir. Se busca recursivamente |
| `OUTPUT_DIR` | Sí | | Donde se escriben los archivos PDF y SVG. Es la carpeta que se sincroniza. Debe estar fuera de `INPUT_DIR` |
| `GDRIVE_DEST` | Sí | | Destino de rclone, en formato `remoto:carpeta` |
| `PYTHON_BIN` | No | `.venv/bin/python3` junto al script | Intérprete de Python con las dependencias instaladas |
| `RCLONE_BIN` | No | `/usr/bin/rclone` | Ruta a rclone (compruébala con `command -v rclone`) |
| `LOG_DIR` | No | La carpeta del script | Donde se escriben los logs. Se crea si no existe |
| `MAX_DELETE` | No | `50` | Número máximo de borrados permitidos en una sola ejecución |
| `CLEANUP_DIR` | No | `/mnt/backup_disk/educacio` | Directorio donde se borran los archivos residuales `paper.prodrafts` y `paper.pdf` tras sincronizar. Se omite de forma segura si no existe o está desmontado |

Bash lee `.env` directamente, así que usa `NOMBRE="valor"` sin espacios alrededor del `=`. Entrecomilla las rutas para que espacios y caracteres como `#` sean seguros. Como el archivo se ejecuta como código shell, usa solo uno de confianza.

Para guardar la configuración en otro lugar, o tener varias configuraciones, define `ENV_FILE`:

```sh
ENV_FILE=/ruta/a/otro.env ./sync.sh
```

### 3. Probarlo

Previsualiza primero la sincronización. `--dry-run` muestra qué se copiaría y qué se borraría sin modificar nada (requiere que `OUTPUT_DIR` ya contenga tus archivos exportados):

```sh
rclone sync "/srv/notes/pdf/" "gdrive:NotesPDF" --exclude ".*" --exclude ".*/**" --dry-run
```

Después ejecuta el script completo. Esta ya es una ejecución real:

```sh
chmod +x sync.sh
./sync.sh; echo "exit=$?"
```

`exit=0` indica que todos los pasos terminaron correctamente. Para comparar ambos lados después:

```sh
rclone check "/srv/notes/pdf/" "gdrive:NotesPDF" --exclude ".*" --exclude ".*/**"
```

### 4. Programarlo

Abre tu crontab con `crontab -e` (sin `sudo`) y añade una línea. Esta configuración lo ejecuta cada 15 minutos:

```cron
*/15 * * * * /usr/bin/flock -n /tmp/prodrafts2pdf.lock $HOME/prodrafts2pdf/sync.sh
```

Ajusta la ruta si clonaste el repositorio en otro lugar. `flock -n` omite una ejecución si la anterior sigue activa. Para forzar una ejecución manual usando el mismo bloqueo:

```sh
/usr/bin/flock -n /tmp/prodrafts2pdf.lock ./sync.sh; echo "exit=$?"
```

### Logs

`export.log` separa cada ejecución, añade fecha, hora y sangría a cada línea y termina con el código de salida:

```
========== Ejecución: 2026-01-15 10:00:00 ==========
    [2026-01-15 10:00:02] (salida del conversor)
---------- Fin: 2026-01-15 10:00:08 (exit=0) ----------
```

`gdrive.log` contiene los mensajes con marca de tiempo propios de rclone entre las líneas `=== Inicio` y `=== Fin`. Una ejecución sin línea de cierre `=== Fin` falló o sigue en curso.

`cleanup.log` registra cada pasada de limpieza bajo una cabecera `========== Limpieza:`, listando con marca de tiempo cada archivo `paper.prodrafts` o `paper.pdf` eliminado (o un aviso si `CLEANUP_DIR` no existe).

Los errores de configuración (falta `.env` o alguna variable) se imprimen en el terminal, no en estos archivos. Los logs no rotan automáticamente; usa `logrotate` o límpialos de vez en cuando.

### Decisiones de diseño

| Decisión | Por qué |
| ----- | ----- |
| La configuración vive en `.env` | El script puede publicarse y actualizarse con `git pull` sin exponer ni sobrescribir rutas personales |
| Un solo script en lugar de dos entradas en cron | La sincronización empieza solo cuando la exportación ha terminado, tarde lo que tarde |
| Detenerse ante el primer error (`set -euo pipefail`) | Si el conversor sale con error, no se sincroniza nada |
| Las variables obligatorias se comprueban primero | Una ruta vacía falla con un mensaje claro antes de ejecutar nada |
| `rclone sync` en lugar de `copy` | Drive se mantiene como una réplica exacta: los archivos nuevos o modificados se suben y los borrados se eliminan |
| Se excluyen archivos y carpetas que empiezan por `.` | Los archivos ocultos, incluido el archivo de huellas `.prodrafts2pdf.json`, son datos locales. Los archivos excluidos que ya estuvieran en Drive no se tocan |
| `--max-delete` | Limita los daños si la carpeta de salida se vacía por error. No protege carpetas con menos archivos que el límite |
| `flock` en cron | Evita ejecuciones solapadas |
| Logs separados y con marca de tiempo | Muestra de un vistazo qué paso falló y en qué ejecución |
| Rutas configurables para los binarios | cron se ejecuta con un entorno mínimo y no activa el entorno virtual |

La sincronización es unidireccional. Los cambios realizados directamente en la carpeta de Drive se sobrescribirán o eliminarán en la siguiente ejecución.

### Solución de problemas de sincronización

| Mensaje / síntoma | Causa y solución |
| ----- | ----- |
| `flock: failed to execute ...` (`exit=69`) | No se pudo iniciar el script. Comprueba la ruta y las dos filas siguientes |
| `Permission denied` | Ejecuta `chmod +x sync.sh`. Para guardar el permiso en Git: `git update-index --chmod=+x sync.sh` |
| `No such file or directory` aunque el archivo existe | Saltos de línea de Windows. Ejecuta `sed -i 's/\r$//' sync.sh .env` |
| `exit=1` sin mensaje al usar `flock` | Otra ejecución mantiene el bloqueo. Compruébalo con `pgrep -af sync.sh` |
| `no existe .../.env` | Créalo a partir de `.env.example` |
| `Falta ... en .env` | Falta una variable obligatoria o está vacía |
| `export.log` termina con un `exit` distinto de cero | La exportación falló, así que no se sincronizó nada. Lee las líneas anteriores |
| Error de autorización en rclone | Ejecuta `rclone config reconnect gdrive:` (usa el nombre de tu remoto) |
| rclone se detiene por el límite de borrado | Revisa los cambios con `--dry-run`. Si son intencionados, sube `MAX_DELETE` |
| `git pull` rechaza sobrescribir `sync.sh` | Revisa `git diff sync.sh`. Para descartar cambios locales: `git checkout sync.sh` |

Para trazar cada comando que ejecuta el script: `bash -x ./sync.sh`. Para ver si cron lo lanzó: `journalctl -u cron --since "20 minutes ago"`.

## Cómo funciona

```
 paquete .prodrafts ──► analizar páginas, trazos, formas, texto, imágenes
        │                                   │
        │                                   ▼
        │               aplicar borrados / movimientos, detectar papel oscuro
        │                                   │
        ▼                                   ▼
 BD biblioteca      ──► nombre + ruta    dibujo vectorial ──► PDF (fondo de página + capa vectorial)
 (copia solo lectura)   de carpetas                       └► SVG (lienzo infinito)
```

1. **Abrir el paquete.** Un `.zip` (o un archivo `.prodrafts` de WebDAV, que es un zip) se extrae a un directorio temporal; una carpeta se lee directamente en su sitio. El formato se detecta por sus archivos (ver [Contenido soportado](#contenido-soportado)).
2. **Analizar el dibujo.** El archivo binario de dibujo se decodifica en trazos con sus puntos, grosores y colores. Se aplican los registros de trazos borrados y movidos para que la página se vea igual que en la app.
3. **Leer los elementos.** Las formas, cuadros de texto, imágenes y tarjetas de enlaces proceden de la base de datos SQLite de la nota (`ZDRAFTBOARDITEM`), con su marco, rotación y opacidad.
4. **Detectar el papel.** Las páginas oscuras se convierten a papel blanco invirtiendo los tonos neutros; los colores se conservan.
5. **Dibujar.** Todo se dibuja a través de una única capa de dibujo que escribe tanto en un lienzo PDF de reportlab como en un lienzo SVG con las mismas llamadas, garantizando que ambas salidas coincidan. Las páginas PDF se fusionan sobre la página de fondo original con pypdf.
6. **Resolver nombre y carpetas.** Primero se busca el UUID: en el nombre del archivo o, si no lo tiene (WebDAV), en el campo `uuid` de `prodrafts-backup.json` dentro del paquete. Luego se busca en la base de datos de la biblioteca (`ZBOARDFILE`: `ZNAME`, `ZUUID`, `ZFATHERFILE`) y se siguen los padres hasta la carpeta raíz. La base de datos, junto con sus archivos `-wal` y `-shm`, se copia primero a un directorio temporal una vez por ejecución. Si la nota no está en la base de datos, se usan `name` y `folders` de `prodrafts-backup.json` (`folders` se lee de fuera hacia dentro). Solo si ninguna fuente conoce la nota se guarda en `_sin_biblioteca/`.
7. **Omitir lo que no ha cambiado.** Se guarda una huella digital SHA-1 (contenido de la nota, opciones de renderizado y el propio script) en `.prodrafts2pdf.json` dentro de `--out-dir`, escribiéndose tras cada nota para que las ejecuciones interrumpidas puedan reanudarse. En archivos zip la huella se calcula sobre los archivos interiores, no sobre el zip en sí, ignorando `prodrafts-backup.json` (su `createdAt` cambia en cada exportación) y `.DS_Store`. Por tanto, volver a exportar por WebDAV una nota sin cambios no la regenera.

### Dónde vive la biblioteca

En macOS la base de datos está en:

```
~/Library/Containers/emmo.prodrafts/Data/Library/Application Support/Prodrafts/MainDrawBoardFile.sqlite
```

Leerla puede requerir conceder a tu terminal **Acceso Total al Disco** (Ajustes del Sistema → Privacidad y seguridad). Las exportaciones normales no guardan el nombre ni las carpetas dentro del paquete `.prodrafts`, motivo por el que se necesita esta base de datos. Las exportaciones WebDAV sí los incluyen (en `prodrafts-backup.json`), por lo que funcionan sin ella. Si ninguna fuente tiene la nota, el script avisa y usa el UUID como nombre de archivo dentro de `_sin_biblioteca/`.

Los caracteres no válidos en nombres de archivo (`/`, `:`) se sustituyen por `-`. Los nombres duplicados en la misma carpeta reciben un sufijo ` (2)`, ` (3)`, comparando sin distinguir mayúsculas de minúsculas como hace macOS.

## Contenido soportado

**Formato actual** (páginas con fondos PDF):

```
<UUID>.prodrafts/
├── meta.plist
├── pageIndex.plist                 orden de páginas y PDF de fondo de cada una
├── drawings/*.com.apple.drawing    trazos de cada página
├── attachments/                    PDF de fondo, imágenes (PNG, HEIC, ...)
├── note.database.sqlite            formas, texto RTF, imágenes colocadas
├── thumbnail.jpeg
├── prodrafts-backup.json           solo en exportaciones WebDAV: uuid, name, folders
└── search/
```

**Formato antiguo** (lienzo infinito de una sola página): `draw.data`, `draft.database.sqlite`, `draft.data.model` y `File/`. Las exportaciones WebDAV de este formato también incluyen `prodrafts-backup.json`. No hay página de fondo, así que el tamaño de página se ajusta al cuadro delimitador del contenido más un margen y se exporta como SVG.

| Contenido | Soporte |
| ----- | ----- |
| Trazos de lápiz | Vectoriales, grosor variable, subrayadores translúcidos |
| Borrador y trazos movidos | Segmentos borrados eliminados, trazos movidos dibujados en su posición |
| PDF de fondo | Conservados como fondo de página |
| Imágenes | PNG, JPEG, HEIC, con posición, rotación y opacidad |
| Cuadros de texto | RTF como texto real, incluidas tablas |
| Formas y líneas | Rellenos, bordes, líneas discontinuas, esquinas redondeadas |
| Tarjetas de enlaces | Dibujadas como tarjeta con título y dominio (cualquier tipo de elemento con URL, no solo el 13); clicables solo con esquemas seguros (http/https, `mailto:`, `tel:`; un host `www.` pelado pasa a https) |
| Capa de texto OCR | Texto invisible y seleccionable desde el OCR `search/` de la nota, para buscar en páginas manuscritas (`--no-ocr` para quitarla) |
| Papel oscuro | Convertido a papel blanco con tonos neutros invertidos |

La salida SVG usa coordenadas ajustadas al tamaño de página para las rutas (no las enormes coordenadas brutas del lienzo, que pierden precisión en algunos visores), aplica una matriz en textos e imágenes e incluye un rectángulo blanco con `id="fondo"` que puedes eliminar si quieres fondo transparente. El texto usa Helvética/Arial de las fuentes del sistema del visor.

## Compatibilidad de plataformas

|  | macOS | Linux | Windows |
| ----- | ----- | ----- | ----- |
| Script y paquetes Python | Probado | Probado | No probado; debería funcionar (Python puro + wheels) |
| Búsqueda de nombres/carpetas | Automática (ruta por defecto) | Copia `MainDrawBoardFile.sqlite` (y `-wal`, `-shm`) desde un Mac y pasa `--db`. No hace falta en exportaciones WebDAV | Igual que Linux |
| Obtención de notas | iCloud Drive: `~/Library/Mobile Documents/iCloud~draft/Documents`, o exportación WebDAV | Copiarlas desde un Mac o usar exportación WebDAV | Copiarlas desde un Mac o usar exportación WebDAV |

La biblioteca solo existe en los dispositivos Apple donde se ejecuta Pro Drafts, así que en otros sistemas debes traer las notas y la base de datos desde un Mac o usar exportaciones WebDAV, que llevan sus propios nombres y carpetas.

## Limitaciones

* Formato no oficial obtenido por ingeniería inversa; actualizaciones de la app pueden romperlo.
* El grosor de trazo y la escala del lienzo están calibrados con notas concretas. Si los trazos se ven más finos o gruesos que en la app, ajusta `--width` y `--canvas-scale`.
* Algunas funciones de la app (como ciertos tipos de formas o mapas mentales) pueden no estar soportadas. Abre un *issue* adjuntando una nota de ejemplo.
* Un paquete sin `pageIndex.plist` ni `draw.data` (por ejemplo, uno que no se haya descargado por completo de iCloud) no se puede convertir y se registra como fallo.
* Mover o renombrar una nota en la app genera una nueva ruta de salida; el archivo antiguo no se borra.
* En exportaciones WebDAV, el nombre y las carpetas son los del momento de la exportación salvo que la base de datos indique otra cosa. Las notas borradas en la app solo se detectan mediante la base de datos de la biblioteca, ya que `prodrafts-backup.json` no tiene indicador de borrado.
* Se asume que el orden de `folders` en `prodrafts-backup.json` va de la carpeta más externa a la más interna. Solo se ha comprobado con carpetas de un nivel; si las carpetas anidadas salen invertidas, abre un *issue*.

## Solución de problemas

| Mensaje / síntoma | Causa y solución |
| ----- | ----- |
| `Faltan dependencias para ...` | Falta un paquete obligatorio en el Python que ejecuta el script. Ejecuta el comando `pip install` que se muestra o activa tu entorno virtual. |
| `no encuentro la nota en la biblioteca ... ni prodrafts-backup.json` | Ni la base de datos ni la propia nota conocen su nombre. Pasa `--db` o expórtala de nuevo por WebDAV. En archivos con UUID, conserva el UUID en el nombre. |
| Las notas WebDAV acaban en `_sin_biblioteca/` | El paquete no tiene `prodrafts-backup.json` (exportación antigua). Pasa `--db` y conserva el UUID en el nombre de archivo. |
| `Operation not permitted` (macOS) | Concede Acceso Total al Disco a tu terminal. |
| `No encuentro pageIndex.plist ni draw.data` | La carpeta no es una nota completa (por ejemplo, no está descargada del todo desde iCloud). |
| Se reexporta todo cada vez | Cambió la huella digital: cambió el script, las opciones de renderizado o la nota. Comprueba que `.prodrafts2pdf.json` esté en `--out-dir`. |
| Faltan imágenes HEIC | Instala `pillow-heif` o asegúrate de tener disponible `sips`, `heif-convert`, ImageMagick o `ffmpeg`. 
