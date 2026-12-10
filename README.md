# LARP para Radeon RX 6600

Variante de LarpCity para compilar en Windows x64. El perfil de prueba usa una RX 6600 de 8 GB, un Ryzen 5 5600 y 24 GB de RAM. Incluye el código Rust, los shaders de reemplazo y el launcher de las pruebas.

## Compilar

Instalá Git, Rust con `rustup`, Visual Studio 2022 Build Tools con la carga de trabajo **Desarrollo para el escritorio con C++**, y un Windows SDK que incluya `dxc.exe`. Rustup lee la versión fijada en `rust-toolchain.toml`. Abrí PowerShell y ejecutá:

```powershell
git clone https://github.com/IsidroEmirPelli/larp-rx6600.git
cd larp-rx6600
cargo build --locked --release -p larp
.\target\release\larp.exe --help
```

Cargo genera el ejecutable en `target\release` con su configuración predeterminada y compila los shaders de reemplazo en `target\shader-replace`.

## Jugar con el perfil probado

Para ejecutar el juego necesitás tus propios archivos y la carpeta `Larp` de un runtime **FULL de LarpCity para Windows AMD**, compatible con v1.3.0-amd. El runtime aporta Direct3D y las bibliotecas de escalado. Para compilar el ejecutable alcanza con los requisitos de la sección anterior. [Guía del proyecto base](docs/setup-and-quickstart.md)

1. Desde la raíz del repositorio ejecutá el siguiente comando. Cambiá la ruta por la carpeta que contiene `bin` en tu runtime FULL.

   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\Preparar-RX6600.ps1 -Runtime "D:\Larp"
   ```

2. Abrí `target\rx6600\configure.cmd` y elegí la carpeta que contiene `game_scarlett_master.exe`.
3. Abrí `target\rx6600\Jugar.cmd`. El primer arranque genera la caché de pipelines. Las siguientes ejecuciones reutilizan la caché de esa PC.

El perfil inicial usa Series S, 1080p, FSR Quality y un presupuesto de streaming de 2304 MiB. RT y la generación de cuadros arrancan apagados. El launcher cierra el proceso si Windows informa 500 MiB o menos de RAM física disponible. LARP elige la cantidad de trabajadores de pipelines según el equipo y aplica su límite de concurrencia para Radeon.

## Diagnóstico

El registro de cada partida está en `target\rx6600\logs\play.log`. Durante la ejecución, el launcher toma una muestra de RAM cada cinco segundos en `logs\ram-*.csv`. Después de un fallo, guarda un resumen en `logs\memoria-<PID>\cierre.json`. Distingue los cierres por protección de RAM, los reinicios del dispositivo gráfico y el fallo conocido del script de pintura. Si se interrumpe Windows, el arranque siguiente conserva los dos registros anteriores en `logs\interrupcion-*`.

En Key Lento se observaron dos reinicios completos de la PC. Windows registró cierres inesperados sin código de bugcheck. En otra ejecución, LARP registró un reinicio del dispositivo gráfico. La causa de los dos reinicios completos sigue abierta. El perfil inicial reduce la carga de prueba y conserva evidencia para investigarlos.

## Procedencia

El código parte de LarpCity `5abf5e339654` y conserva los créditos y la licencia GPL-3.0-or-later del proyecto. Esta variante incluye el cambio local que evita calcular dominadores cuando los cierres de bucle del shader no pueden cambiar, y el perfil de ejecución para RX 6600. [Revisión de origen](https://github.com/larpcity/larp/commit/5abf5e339654a07935ed4b27d3a696c1d3f61f0c) · [Créditos y documentación de LarpCity](README-LarpCity.md) · [Licencia](LICENSE)
