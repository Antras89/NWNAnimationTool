# Windows installer

Download the Setup EXE attached to the preview release linked from PR #2.
Run it, choose a folder, and launch NWN Animation Tool from the Start menu.
No separate Godot or Python installation is needed for posing, TXT editing,
image/video pose detection, or the included library. The installer is unsigned.
It installs for the current Windows user, without administrator rights.

The library contains 1,154 animation files copied from the supplied local
library snapshot on 2026-12-03. Names and folder structure are preserved:
F1/F2/F3, EMOTEGUI Male/Female, additional animations, new CU skill animations,
CU STANCES (including separate In/OUT choices), and CU ANIMATIONS.
The content manifest records each file's SHA-256. Nothing is installed into NWN.
The bundled folders are readable directly from the installation directory.
Use My poses or another writable folder for your edits.

Game previews include the selected weapons, Default hands/feet and Soldier.
Personal user-data preview overrides take precedence over the bundled data.
The content snapshot retains its original authorship; the application GPL
license does not relicense third-party game content.

Binary MDL import/export additionally requires the supported nwnmdlcomp
compiler and relevant NWN game data/supermodels. Configure these in Workshop >
Settings / local folders. The compiler and game installation are not bundled.
The installer includes the Python MDL helper and its Python runtime.

Updates replace application files only. Projects, recovery files, settings,
and personal poses in Godot's user-data directory are not erased by uninstall.
The seven pose-memory slots are session memory: save important poses to files.

## Build

Use Windows x64, Godot 4.7.2 (standard Windows executable), Inno Setup 6,
and the official Python 3.12.10 embedded x64 ZIP. Run installer/Build-Installer.ps1
with -GodotExe, -InnoCompiler, -PythonZip and -PoseModel. PoseModel is the
MediaPipe full pose_landmarker_full.task model. A compatible Python 3.12
installation supplies pip, or -PoseSitePackages supplies the validated packages.
Build outputs stay in dist and are never committed. The checksum is written
beside Setup.exe. The manual GitHub workflow builds the same installer artifact.

## Recent controls

- Mirror Entire Pose / Mirror Selected; independent dual-wield attachments.
- Seven pose slots, accurate selected-part Copy/Paste and T-pose.
- Key timing; Ghost poses; timeline Ctrl+C / Ctrl+V preserving spacing.
- Free R weapon / Free L weapon: freeze weapon placement while editing.
- Pin L/R foot: Set records solved joint transforms; pins restore on their key.
  Save on an existing key and pose-memory Save also capture the solved pose.
- Save animation parts: only checked nodes receive transform tracks.
- Duration hundredths, floor/background grid, joint markers, responsive toolbars.

Automated validation covers both mannequins, saved/exported transforms,
32 reference round trips, clipboard, mirror, locks, project recovery and
library behavior. In-game combat layering and visual motion quality still
require in-game review; editor flags do not add runtime NWN constraints.

## Preview 2026.12.04 fixes

- Male/Female switching preserves the visible edited pose and weapon visibility.
- Mirror Selected rebases mirrored rotations onto unchanged parents.
- Alt+Shift timeline dragging extends duration when necessary and retains key spacing.
