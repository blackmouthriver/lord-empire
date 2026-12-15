# Entorno de desarrollo en Windows 11

Guía paso a paso para dejar listo el PC de jhonnatan. Celular de pruebas: Motorola Moto G22.

## 1. Godot 4.8

1. Descarga **Godot 4.8 stable, edición estándar (no .NET), Windows 64 bits** desde godotengine.org.
2. Descomprime en `C:\Herramientas\Godot\`. Quedan dos archivos: `Godot_v4.8-stable_win64.exe` (editor) y `Godot_v4.8-stable_win64_console.exe` (para la terminal).
3. Crea la variable de entorno de usuario `GODOT` con la ruta completa del `_console.exe`
   (Inicio → "variables de entorno" → Variables de usuario → Nueva).

## 2. Git y Python

1. Git para Windows (git-scm.com). Durante la instalación deja "Checkout as-is, commit as-is"; el repositorio ya normaliza los finales de línea con `.gitattributes`.
2. Python 3.12 o superior (python.org), marcando **Add python.exe to PATH**.
3. En una terminal (PowerShell), dentro de la carpeta del proyecto:

```powershell
py -m pip install -r requirements-dev.txt
py tools\install_addons.py
py -m pre_commit install
```

## 3. Probar que todo funciona

```powershell
.\tools\run_tests.ps1
```

Debe terminar con `16 test cases | 0 errors | 0 failures`. Luego abre `project.godot` con el editor: verás la pantalla azul con el título y "Dinero: $0".

Si PowerShell no deja correr el script: `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned`.

## 4. Subir a GitHub (repositorio privado)

1. En github.com crea un repositorio **privado** llamado `lord-empire`, sin README, sin .gitignore y sin licencia (ya vienen en el proyecto).
2. En PowerShell, dentro de la carpeta del proyecto:

```powershell
git init -b main
git add .
git commit -m "chore: estructura inicial del proyecto (fase 0)"
git remote add origin https://github.com/blackmouthriver/lord-empire.git
git push -u origin main
```

3. Conecta GitHub a Claude ([claude.ai/connect-github](https://claude.ai/connect-github)) y dale acceso a `lord-empire`, para que Claude pueda abrir ramas y pull requests.

## 5. Android y el Moto G22

1. Sigue la guía oficial de Godot **"Exporting for Android"**: instala el JDK y el Android SDK que indique (ya tienes Android Studio, así que el SDK suele estar en `%LOCALAPPDATA%\Android\Sdk`). En Godot: Editor → Configuración del editor → Export → Android, y apunta las rutas del JDK y del SDK.
2. En Godot: Proyecto → Instalar plantilla de compilación de Android y Editor → Administrar plantillas de exportación → descargar 4.8.
3. En el Moto G22: Ajustes → Acerca del teléfono → toca 7 veces "Número de compilación". Luego Ajustes → Sistema → Opciones de desarrollador → activa **Depuración por USB**.
4. Conecta el celular por USB, acepta la huella del PC y en Godot usa el botón de **despliegue en un clic** (ícono de Android arriba a la derecha).

**Sobre el Moto G22:** es gama baja (Helio G37, 4 GB de RAM). Por eso el proyecto usa el renderizador **Compatibility** (OpenGL ES 3), que es el recomendado para 2D en celulares modestos. Si el juego va fluido ahí, irá fluido en casi cualquier Android.

## 6. SonarQube Cloud (opcional en la fase 0)

1. Entra a sonarcloud.io con tu cuenta de GitHub e importa `lord-empire` (plan gratis).
2. Copia la organización y la clave del proyecto en `sonar-project.properties`.
3. En GitHub → Settings → Secrets and variables → Actions: crea el secreto `SONAR_TOKEN` y la variable `SONAR_ENABLED` = `true`.
