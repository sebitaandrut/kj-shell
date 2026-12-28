pragma Singleton
import QtQuick
import Quickshell

QtObject {
    id: root

    // Detect system locale once at startup (es* -> "es", everything else -> "en"; 0 idle cost)
    readonly property string localeCode: {
        const candidates = [
            Quickshell.env("LC_ALL"),
            Quickshell.env("LC_MESSAGES"),
            Quickshell.env("LANGUAGE"),
            Quickshell.env("LANG"),
            Qt.locale().name
        ];
        for (let i = 0; i < candidates.length; ++i) {
            const raw = (candidates[i] || "").trim().toLowerCase();
            if (raw.length === 0 || raw === "c" || raw === "posix") {
                continue;
            }
            const first = raw.split(":")[0];
            if (first === "es" || first.startsWith("es_") || first.startsWith("es-")) {
                return "es";
            }
            return "en";
        }
        return "en";
    }
    readonly property bool isSpanish: localeCode === "es"

    function tr(enText, esText) {
        return isSpanish ? esText : enText;
    }

    // Top bar & audio
    readonly property string audioVolume: tr("Volume", "Volumen")
    readonly property string audioMuted: tr("Muted", "Silencio")
    readonly property string audioDefaultOutput: tr("System Audio", "Audio del sistema")

    // TopBar & Window Switcher
    readonly property string switcherMinimized: tr("Minimized", "Minimizada")

    // Files Manager (FilesWindow)
    readonly property string filesTitle: tr("Files", "Archivos")
    readonly property string filesPlaces: tr("PLACES", "LUGARES")
    readonly property string filesDevices: tr("DEVICES", "DISPOSITIVOS")
    readonly property string filesDeviceConnectedTitle: tr("Device connected", "Dispositivo conectado")
    readonly property string filesDeviceRemovedTitle: tr("Device disconnected", "Dispositivo desconectado")
    readonly property string filesDeviceMounted: tr("Device mounted", "Dispositivo montado")
    readonly property string filesDeviceEjected: tr("Safe to remove", "Ya podés retirarlo de forma segura")
    readonly property string filesDeviceUnmounted: tr("Device unmounted", "Dispositivo desmontado")
    readonly property string filesDeviceMounting: tr("Mounting...", "Montando...")
    readonly property string filesDeviceUnmounting: tr("Unmounting...", "Desmontando...")
    readonly property string filesFilterPlaceholder: tr("Search files...", "Buscar archivos...")
    readonly property string filesSearching: tr("Searching...", "Buscando...")
    readonly property string filesEmptyFolder: tr("This folder is empty", "Esta carpeta está vacía")
    readonly property string filesNoMatches: tr("No matches", "Sin coincidencias")
    readonly property string filesDeviceOpError: tr("Device operation failed.", "Error en la operación del dispositivo.")
    readonly property string filesReadDirError: tr("Could not read folder.", "No se pudo leer la carpeta.")
    readonly property string filesOpDone: tr("Done", "Listo")
    readonly property string filesOpError: tr("Operation failed.", "Error en la operación.")
    readonly property string filesOpCancelled: tr("Operation cancelled", "Operación cancelada")
    readonly property string filesOpStoppedCode: tr("Operation stopped (code ", "La operación se detuvo (código ")
    readonly property string filesDeletedPermanent: tr("Permanently deleted", "Eliminado permanentemente")
    readonly property string filesFolderCreated: tr("Folder created", "Carpeta creada")
    readonly property string filesRenamed: tr("Renamed", "Renombrado")
    readonly property string filesCopiedClipboard: tr("Copied to clipboard", "Copiado al portapapeles")
    readonly property string filesCutClipboard: tr("Cut", "Cortado")
    readonly property string filesMovedHere: tr("Moved here", "Movido aquí")
    readonly property string filesPastedHere: tr("Pasted here", "Pegado aquí")
    readonly property string filesMovedToTrash: tr("Moved to Trash", "Movido a la papelera")
    readonly property string filesRestored: tr("Restored", "Restaurado")
    readonly property string filesTrashEmptied: tr("Trash emptied", "Papelera vaciada")
    readonly property string filesPathCopied: tr("Path copied", "Ruta copiada")
    readonly property string filesExtracting: tr("Extracting", "Extrayendo")
    readonly property string filesCompressing: tr("Compressing", "Comprimiendo")
    readonly property string filesArchiveBadge: tr("Archive", "Comprimido")
    readonly property string filesTruncatedNotice: tr("Showing first 2000 items", "Mostrando primeros 2000 elementos")
    readonly property string filesItemsSingular: tr("item", "elemento")
    readonly property string filesItemsPlural: tr("items", "elementos")
    readonly property string filesSelectedSingular: tr("selected", "seleccionado")
    readonly property string filesSelectedPlural: tr("selected", "seleccionados")
    readonly property string filesCtxOpen: tr("Open", "Abrir")
    readonly property string filesCtxSetWallpaper: tr("Set as wallpaper", "Usar como fondo de pantalla")
    readonly property string filesCtxMountIso: tr("Mount image (.iso)", "Montar imagen (.iso)")
    readonly property string filesCtxExtractHere: tr("Extract here", "Extraer aquí")
    readonly property string filesCtxExtractTo: tr("Extract to...", "Extraer en...")
    readonly property string filesCtxCompressZip: tr("Compress to .zip", "Comprimir en .zip")
    readonly property string filesCtxCopy: tr("Copy", "Copiar")
    readonly property string filesCtxCut: tr("Cut", "Cortar")
    readonly property string filesCtxPaste: tr("Paste", "Pegar")
    readonly property string filesCtxRename: tr("Rename", "Renombrar")
    readonly property string filesCtxCopyPath: tr("Copy path", "Copiar ruta")
    readonly property string filesCtxRestore: tr("Restore", "Restaurar")
    readonly property string filesTrash: tr("Trash", "Papelera")
    readonly property string filesCtxTrash: tr("Move to Trash", "Mover a la papelera")
    readonly property string filesNewFolderTitle: tr("New folder", "Nueva carpeta")
    readonly property string filesNewFolderPlaceholder: tr("Folder name...", "Nombre de la carpeta...")
    readonly property string filesRenameTitle: tr("Rename item", "Renombrar elemento")
    readonly property string filesExtractToTitle: tr("Extract to folder", "Extraer en carpeta")
    readonly property string filesExtractToPlaceholder: tr("Destination path...", "Ruta destino...")
    readonly property string filesPasswordTitle: tr("Protected archive", "Archivo protegido")
    readonly property string filesPasswordDesc: tr("Enter the password to extract the archive:", "Ingresá la contraseña para extraer el archivo:")
    readonly property string filesPasswordPlaceholder: tr("Password...", "Contraseña...")
    readonly property string filesExecWarnTitle: tr("Executable file", "Archivo ejecutable")
    readonly property string filesExecWarnDesc: tr("For security, scripts and binaries are not executed directly. Open it with the associated app anyway?", "Por seguridad, no se ejecutan scripts ni binarios directamente. ¿Deseás abrirlo igualmente con la app asociada?")
    readonly property string filesExecOpenAnyway: tr("Open anyway", "Abrir igualmente")

    // Built-in Media Viewer (MediaViewerWindow)
    readonly property string mediaViewerTitle: tr("Gallery", "Galería")
    readonly property string mediaOpenExternal: tr("Open externally", "Abrir externamente")
    readonly property string mediaLoadError: tr("Unable to load file", "No se pudo cargar el archivo")
    readonly property string mediaSvgTooLarge: tr("SVG file exceeds the 8 MB safety limit", "El archivo SVG supera el límite seguro de 8 MB")
    readonly property string mediaVideoMissingBackend: tr("Install qt6-multimedia and qt6-multimedia-ffmpeg to play videos natively.", "Instalá qt6-multimedia y qt6-multimedia-ffmpeg para reproducir videos de forma nativa.")
    readonly property string filesEmptyTrashBtn: tr("Empty Trash", "Vaciar papelera")
    readonly property string filesEmptyTrashTitle: tr("Empty Trash", "Vaciar papelera")
    readonly property string filesEmptyTrashDesc: tr("All items in Trash will be permanently deleted.", "Se eliminarán permanentemente todos los elementos en la papelera.")
    readonly property string filesPermDeleteTitle: tr("Delete permanently", "Eliminar permanentemente")
    readonly property string filesPermDeleteDesc: tr("This action will permanently delete the selected items without moving them to Trash and cannot be undone.", "Esta acción eliminará los elementos seleccionados sin pasar por la papelera y no se puede deshacer.")
    readonly property string filesCtxDeletePerm: tr("Delete permanently", "Eliminar permanentemente")
    readonly property string filesCreateBtn: tr("Create", "Crear")
    readonly property string filesExtractBtn: tr("Extract", "Extraer")
    readonly property string filesInvalidNameHint: tr("Slashes (/), empty names, and . / .. are not allowed", "No se permiten barras (/), nombres vacíos ni . / ..")

    // Application launcher
    readonly property string launcherSearchPlaceholder: tr("Search applications...", "Buscar aplicaciones...")
    readonly property string launcherEmpty: tr("No applications found", "No se encontraron aplicaciones")

    // Greeter (greetd)
    readonly property string greeterTitle: tr("Sign in", "Iniciar sesión")
    readonly property string greeterSessionLabel: tr("Wayland Session", "Sesión Wayland")
    readonly property string greeterUserLabel: tr("User", "Usuario")
    readonly property string greeterUserPlaceholder: tr("Username", "Nombre de usuario")
    readonly property string greeterPasswordLabel: tr("Password", "Contraseña")
    readonly property string greeterPasswordPlaceholder: tr("Enter your password", "Ingresá tu contraseña")
    readonly property string greeterSubmit: tr("Sign in", "Entrar")
    readonly property string greeterAuthenticating: tr("Verifying...", "Verificando...")
    readonly property string greeterLaunching: tr("Starting session...", "Iniciando sesión...")
    readonly property string greeterUserRequired: tr("Enter a username", "Ingresá un nombre de usuario")
    readonly property string greeterAuthFailed: tr("Invalid username or password", "Usuario o contraseña incorrectos")
    readonly property string greeterUnavailable: tr("greetd service unavailable", "Servicio greetd no disponible")

    // Notifications
    readonly property string notificationFallbackApp: tr("System", "Sistema")
    readonly property string notificationsTitle: tr("Notifications", "Notificaciones")
    readonly property string notificationsClearAll: tr("Clear all", "Limpiar todo")
    readonly property string notificationsEmpty: tr("No pending notifications", "Sin notificaciones pendientes")

    // Lock screen
    readonly property string lockTitle: tr("Session locked", "Sesión bloqueada")
    readonly property string lockPasswordPlaceholder: tr("Enter your password", "Ingresá tu contraseña")
    readonly property string lockUnlock: tr("Unlock", "Desbloquear")
    readonly property string lockChecking: tr("Verifying...", "Verificando...")
    readonly property string lockAuthFailed: tr("Incorrect password", "Contraseña incorrecta")
    readonly property string lockSuspend: tr("Suspend", "Suspender")

    // Theme & Settings
    readonly property string themeLight: tr("Light", "Claro")
    readonly property string themeDark: tr("Dark", "Oscuro")
    readonly property string settingsTitle: tr("Settings", "Configuración")
    readonly property string settingsSearchPlaceholder: tr("Search settings...", "Buscar ajuste...")
    readonly property string settingsSearchResultsTitle: tr("Search results", "Resultados de búsqueda")
    readonly property string settingsSearchEmptyPrefix: tr("No results for", "Sin resultados para")
    readonly property string settingsSaved: tr("Changes saved", "Cambios guardados")
    readonly property string settingsApplying: tr("Applying changes...", "Aplicando cambios...")
    readonly property string settingsSpecsCopied: tr("Specifications copied", "Especificaciones copiadas")
    readonly property string settingsSectionWallpaper: tr("Wallpaper", "Fondo de pantalla")
    readonly property string settingsWallpaperDefault: tr("Default", "Predeterminado")
    readonly property string settingsWallpaperHint: tr("Images from your Pictures folder. You can also right-click any image in Files.", "Imágenes de tu carpeta Imágenes. También podés usar cualquier imagen con clic derecho en Archivos.")
    readonly property string settingsWallpaperEmpty: tr("No images in your Pictures folder yet", "Todavía no hay imágenes en tu carpeta Imágenes")
    readonly property string settingsWallpaperOpenFolder: tr("Open folder", "Abrir carpeta")
    readonly property string settingsTabSystem: tr("System", "Sistema")
    readonly property string settingsTabAppearance: tr("Appearance", "Apariencia")
    readonly property string settingsTabTypography: tr("Typography", "Tipografía")
    readonly property string settingsTabDisplay: tr("Display", "Pantalla")
    readonly property string settingsTabInput: tr("Keyboard & Input", "Teclado y entrada")
    readonly property string settingsTabSound: tr("Sound", "Sonido")
    readonly property string settingsTabPower: tr("Power", "Energía")
    readonly property string settingsTabShell: tr("Bar & Weather", "Barra y clima")
    readonly property string settingsTabShortcuts: tr("Shortcuts & Startup", "Atajos e inicio")

    // Settings — Sound tab
    readonly property string settingsSectionOutputAudio: tr("Audio Output", "Salida de audio")
    readonly property string settingsAudioDeviceLabel: tr("Output Devices", "Dispositivos de salida")
    readonly property string settingsAudioUnavailable: tr("No active output device", "Sin dispositivo de salida activo")
    readonly property string settingsAudioDefaultBadge: tr("Default", "Predeterminado")
    readonly property string settingsAudioVolumeLabel: tr("Output Volume", "Volumen de salida")
    readonly property string settingsAudioMuteLabel: tr("Mute Output", "Silenciar salida")
    readonly property string settingsSectionAppMixer: tr("Applications", "Aplicaciones")
    readonly property string settingsAudioNoApps: tr("No applications are currently playing audio", "Ninguna aplicación está reproduciendo audio")
    readonly property string settingsAudioRouteLabel: tr("Output", "Salida")
    readonly property string settingsSectionSystemSounds: tr("System Sounds", "Sonidos del sistema")
    readonly property string settingsSoundsMasterLabel: tr("Enable Shell Sounds", "Activar sonidos de la shell")
    readonly property string settingsSoundsMasterDesc: tr("Tactile ceramic cues for screenshots, recording, and notifications", "Sonidos cerámicos táctiles para capturas, grabación y notificaciones")
    readonly property string settingsSoundsVolLabel: tr("Effects Volume", "Volumen de efectos")
    readonly property string settingsSoundsCaptureLabel: tr("Capture & Recording", "Capturas y grabación")
    readonly property string settingsSoundsCaptureDesc: tr("Shutter click and recording start/stop chimes", "Obturador al capturar y tonos al iniciar o detener grabación")
    readonly property string settingsSoundsNotifLabel: tr("Notifications & Alerts", "Notificaciones y alertas")
    readonly property string settingsSoundsNotifDesc: tr("Subtle droplet chime for notifications and muted alert tone", "Toque sutil para notificaciones y aviso contenido para alertas")
    readonly property string settingsSoundsPreviewLabel: tr("Preview Sounds", "Probar sonidos")
    readonly property string settingsSoundShutter: tr("Screenshot", "Captura")
    readonly property string settingsSoundRecStart: tr("Rec Start", "Grabar")
    readonly property string settingsSoundRecStop: tr("Rec Stop", "Detener")
    readonly property string settingsSoundNotify: tr("Notification", "Notificación")
    readonly property string settingsSoundAlert: tr("Alert", "Alerta")

    // Settings — System tab (Hardware Specifications)
    readonly property string settingsShellName: "kj-shell"
    readonly property string settingsShellVersion: "v1.0"
    readonly property string settingsCopySpecs: tr("Copy specifications", "Copiar especificaciones")
    readonly property string settingsCopied: tr("Copied", "Copiado")
    readonly property string settingsHwCpu: tr("Processor", "Procesador")
    readonly property string settingsHwGpu: tr("Graphics", "Gráficos")
    readonly property string settingsHwRam: tr("Memory", "Memoria")
    readonly property string settingsHwBoard: tr("Motherboard", "Placa base")
    readonly property string settingsHwStorage: tr("Storage", "Almacenamiento")
    readonly property string settingsHwDisplay: tr("Display", "Pantalla")
    readonly property string settingsHwSession: tr("Environment & Session", "Entorno y sesión")
    readonly property string settingsConfigValid: tr("config.toml valid", "config.toml válido")
    readonly property string settingsConfigInvalid: tr("config.toml error", "Error en config.toml")
    readonly property string settingsRefresh: tr("Refresh", "Actualizar")
    readonly property string settingsHintClose: tr("Close", "Cerrar")
    readonly property string settingsHintSearch: tr("Search", "Buscar")

    // Settings — Appearance tab
    readonly property string settingsSectionThemeMotion: tr("Theme & Speed", "Tema y velocidad")
    readonly property string settingsMotionLabel: tr("Animation speed", "Velocidad de animaciones")
    readonly property string settingsMotionDesc: tr("Adjust transition speed from slow to instant", "Ajustá la rapidez de transiciones y controles")
    readonly property string settingsAnimSlow: tr("Slow", "Lento")
    readonly property string settingsAnimRelaxed: tr("Relaxed", "Suave")
    readonly property string settingsAnimNormal: tr("Normal", "Normal")
    readonly property string settingsAnimFast: tr("Fast", "Rápido")
    readonly property string settingsAnimInstant: tr("Instant", "Instantáneo")
    readonly property string settingsAutoThemeLabel: tr("Automatic theme by time", "Cambio automático según la hora")
    readonly property string settingsAutoThemeDesc: tr("Switch automatically between Light and Dark mode", "Alternar entre modo Claro y Oscuro automáticamente")
    readonly property string settingsAutoThemeLightAt: tr("Light from", "Claro desde")
    readonly property string settingsAutoThemeDarkAt: tr("Dark from", "Oscuro desde")
    readonly property string settingsAutoThemeDisabledTitle: tr("Automatic theme disabled", "Tema automático desactivado")
    readonly property string settingsAutoThemeDisabledBody: tr("Scheduled theme switching was active and has been turned off due to manual change.", "El cambio automático según la hora estaba activo y se desactivó al cambiar el tema manualmente.")

    // Settings — Power & Idle tab
    readonly property string settingsSectionPowerIdle: tr("Automatic Idle Actions", "Acciones por inactividad")
    readonly property string settingsPowerScreenOffLabel: tr("Turn off display", "Apagar pantalla")
    readonly property string settingsPowerScreenOffDesc: tr("Power off monitors after inactivity (DPMS)", "Apagar los monitores tras inactividad (DPMS)")
    readonly property string settingsPowerLockLabel: tr("Lock screen", "Bloquear pantalla")
    readonly property string settingsPowerLockDesc: tr("Lock the Wayland session automatically", "Bloquear la sesión Wayland automáticamente")
    readonly property string settingsPowerSuspendLabel: tr("Suspend system", "Suspender equipo")
    readonly property string settingsPowerSuspendDesc: tr("Put the computer to sleep after inactivity", "Entrar en suspensión tras inactividad")
    readonly property string settingsPowerNever: tr("Never", "Nunca")
    readonly property string settingsSectionPowerBehavior: tr("Behavior", "Comportamiento")
    readonly property string settingsPowerLockBeforeSuspendLabel: tr("Lock before suspending", "Bloquear antes de suspender")
    readonly property string settingsPowerLockBeforeSuspendDesc: tr("Always require password after waking from sleep", "Pedir contraseña al volver de la suspensión")
    readonly property string settingsPowerInhibitorsLabel: tr("Respect media & fullscreen inhibitors", "Respetar videos y pantalla completa")
    readonly property string settingsPowerInhibitorsDesc: tr("Pause idle timers during video playback or games", "Pausar los temporizadores durante reproducción o juegos")
    readonly property string settingsSectionPowerQuick: tr("Quick Actions", "Acciones inmediatas")
    readonly property string settingsPowerScreenOffNow: tr("Turn off display now", "Apagar pantalla")
    readonly property string settingsSectionGtk: tr("GTK & Qt Applications", "Aplicaciones GTK y Qt")
    readonly property string settingsGtkThemeLabel: tr("GTK Theme (GTK3 / GTK4)", "Tema GTK (GTK3 / GTK4)")
    readonly property string settingsGtkThemeDesc: tr("Synced with gsettings and settings.ini", "Sincronizado con gsettings y settings.ini")
    readonly property string settingsCursorPackLabel: tr("Cursor theme", "Tema de cursor")
    readonly property string settingsCursorSizeLabel: tr("Cursor size", "Tamaño de cursor")
    readonly property string settingsQtSyncLabel: tr("Sync Qt apps with Ceramic Coral", "Sincronizar apps Qt con Cerámica Coral")
    readonly property string settingsQtStyleLabel: tr("Qt widget style", "Estilo de controles Qt")
    readonly property string settingsQtMissingBanner: tr("Install qt6ct to apply the palette to Qt apps (sudo pacman -S qt6ct)", "Instalá qt6ct para aplicar la paleta en apps Qt (sudo pacman -S qt6ct)")
    readonly property string settingsQtEnvHint: tr("Add QT_QPA_PLATFORMTHEME = \"qt6ct\" under [env] in umbriel/config.toml to enable it in Qt apps", "Agregá QT_QPA_PLATFORMTHEME = \"qt6ct\" en [env] de umbriel/config.toml para activarlo en apps Qt")
    readonly property string settingsQtInactive: tr("Qt not synced", "Qt sin sincronizar")
    readonly property string settingsPreviewTitle: tr("GTK & Qt Preview", "Vista previa GTK y Qt")
    readonly property string settingsPreviewSecondary: tr("Secondary", "Secundario")
    readonly property string settingsPreviewPrimary: tr("Primary action", "Acción principal")

    // Settings — Typography tab (Phase 2)
    readonly property string settingsSectionFonts: tr("Font Families", "Familias tipográficas")
    readonly property string settingsUiFontLabel: tr("Interface font", "Fuente de interfaz")
    readonly property string settingsMonoFontLabel: tr("Monospace font", "Fuente monoespaciada")
    readonly property string settingsFontSearchPlaceholder: tr("Filter installed fonts...", "Filtrar fuentes instaladas...")
    readonly property string settingsFontAllToggle: tr("All", "Todas")
    readonly property string settingsFontLoading: tr("Reading installed fonts...", "Leyendo fuentes instaladas...")
    readonly property string settingsFontScaleLabel: tr("Base scale", "Escala base")
    readonly property string settingsSectionFontSizes: tr("Font sizes", "Tamaños de fuente")
    readonly property string settingsFontSizeUiLabel: tr("Interface (UI)", "Interfaz (UI)")
    readonly property string settingsFontSizeUiDesc: tr("Body text, buttons, menus, GTK and Qt apps", "Textos, botones, menús y apps GTK/Qt")
    readonly property string settingsFontSizeTitleLabel: tr("Titles & top bar", "Títulos y barra superior")
    readonly property string settingsFontSizeTitleDesc: tr("Top bar clock, window titles and headings", "Reloj de la barra, títulos y encabezados")
    readonly property string settingsFontSizeMonoLabel: tr("Monospace", "Monoespaciada")
    readonly property string settingsFontSizeMonoDesc: tr("Shortcuts, commands and technical text", "Atajos, comandos y texto técnico")
    readonly property string settingsFontSizeDisplayLabel: tr("Clock & display", "Reloj y pantalla")
    readonly property string settingsFontSizeDisplayDesc: tr("Lock screen, greeter and weather hero", "Bloqueo, inicio de sesión y clima")
    readonly property string settingsFontRenderLabel: tr("Glyph rendering", "Renderizado de glifos")
    readonly property string settingsFontRenderNative: tr("Native (1:1)", "Nativo (1:1)")
    readonly property string settingsFontRenderQt: tr("Qt Smoothing", "Suavizado Qt")
    readonly property string settingsSectionFontPreview: tr("Live preview", "Vista previa en vivo")
    readonly property string settingsFontPreviewSampleTitle: tr("· Initial Setup — Documentation", "· Configuración Inicial — Documentación")
    readonly property string settingsFontSyncCaption: tr("Synced with kj-shell, GTK, and Qt", "Sincronizado con kj-shell, GTK y Qt")
    readonly property string settingsReset: tr("Reset", "Restablecer")

    // Settings — Input tab (Phase 3)
    readonly property string settingsSectionKeyboard: tr("Keyboard", "Teclado")
    readonly property string settingsKbLayoutsLabel: tr("Active layouts", "Distribuciones activas")
    readonly property string settingsKbLayoutsDesc: tr("The first layout is the primary layout", "La primera distribución es la principal")
    readonly property string settingsKbAddLayout: tr("Add", "Agregar")
    readonly property string settingsKbCustomPlaceholder: tr("XKB code (e.g. br, fr)...", "Código XKB (ej. br, fr)...")
    readonly property string settingsKbVariantLabel: tr("Keyboard variant", "Variante de teclado")
    readonly property string settingsKbVariantDefault: tr("Default", "Estándar")
    readonly property string settingsKbToggleLabel: tr("Switch shortcut", "Atajo de conmutación")
    readonly property string settingsKbToggleNone: tr("None", "Ninguno")
    readonly property string settingsKbToggleAltShift: "Alt + Shift"
    readonly property string settingsKbToggleWinSpace: tr("Super + Space", "Super + Espacio")
    readonly property string settingsKbToggleCaps: tr("Caps Lock", "Bloq Mayús")
    readonly property string settingsKbRepeatDelayLabel: tr("Repeat delay", "Retardo de repetición")
    readonly property string settingsKbRepeatRateLabel: tr("Repeat rate", "Tasa de repetición")
    readonly property string settingsKbTestPlaceholder: tr("Type here to test layout and key repeat...", "Probá escribir acá para verificar la distribución y repetición...")
    readonly property string settingsSectionMouse: tr("Mouse & Pointer", "Mouse y puntero")
    readonly property string settingsMouseSensLabel: tr("Sensitivity", "Sensibilidad")
    readonly property string settingsMouseAccelLabel: tr("Acceleration profile", "Perfil de aceleración")
    readonly property string settingsMouseAccelFlat: tr("Flat", "Plana")
    readonly property string settingsMouseAccelAdaptive: tr("Adaptive", "Adaptativa")
    readonly property string settingsMouseNatScrollLabel: tr("Natural scrolling", "Desplazamiento natural")
    readonly property string settingsMouseLeftHandedLabel: tr("Left-handed mode", "Modo para zurdos")
    readonly property string settingsSectionTouchpad: "Touchpad"
    readonly property string settingsTpEnabledLabel: tr("Enable touchpad", "Habilitar touchpad")
    readonly property string settingsTpTapLabel: tr("Tap to click", "Tocar para hacer clic")
    readonly property string settingsTpDwtLabel: tr("Disable while typing", "Desactivar al escribir")
    readonly property string settingsInputValidationFallback: tr("Could not validate config.toml", "No se pudo validar config.toml")

    // Settings — Bar & Weather tab
    readonly property string settingsSectionWeather: tr("Weather (Open-Meteo)", "Clima (Open-Meteo)")
    readonly property string settingsCitySearchLabel: tr("City", "Ciudad")
    readonly property string settingsCitySearchPlaceholder: tr("Search city...", "Buscar ciudad...")
    readonly property string settingsCitySearching: tr("Searching cities...", "Buscando ciudades...")
    readonly property string settingsCityNoResults: tr("No results", "Sin resultados")
    readonly property string settingsWeatherUnitLabel: tr("Temperature unit", "Unidad de temperatura")
    readonly property string settingsWeatherRefreshLabel: tr("Background refresh", "Actualización pasiva")
    readonly property string settingsSectionBar: tr("Center Island & Notifications", "Isla Central y notificaciones")
    readonly property string settingsClockFormatLabel: tr("Clock format", "Formato de reloj")
    readonly property string settingsShowActiveWinLabel: tr("Show active window in island", "Mostrar Ventana activa en la isla")
    readonly property string settingsShowActiveWinDesc: tr("Icon + bold app name (title on hover)", "Ícono + nombre en negrita (título al hover)")
    readonly property string settingsTrayLimitLabel: tr("Visible tray limit", "Límite visible en bandeja")
    readonly property string settingsToastDurationLabel: tr("Notification duration", "Duración de notificaciones")

    // Settings — Display tab (Phase 4)
    readonly property string settingsDisplayRevertTitle: tr("Does this display configuration look right?", "¿Se ve bien este ajuste de pantalla?")
    readonly property string settingsDisplayRevertSubtitle: tr("Keep these changes? Reverting in", "¿Querés aplicarlo de manera definitiva? Revirtiendo en")
    readonly property string settingsDisplayRevertBtn: tr("Revert", "Revertir")
    readonly property string settingsDisplayKeepBtn: tr("Keep", "Conservar")
    readonly property string settingsDisplayRevertedToast: tr("Display configuration reverted", "Configuración de pantalla revertida")
    readonly property string settingsSectionOutput: tr("Detected Output & Mode", "Salida detectada y modo")
    readonly property string settingsDisplayResLabel: tr("Resolution", "Resolución")
    readonly property string settingsDisplayHzLabel: tr("Refresh rate", "Tasa de refresco")
    readonly property string settingsDisplayScaleLabel: tr("Output scale", "Escala de salida")
    readonly property string settingsDisplayTransformLabel: tr("Rotation", "Rotación")
    readonly property string settingsDisplayTransformNormal: "Normal"
    readonly property string settingsSectionColorSync: tr("Color & Sync", "Color y sincronización")
    readonly property string settingsDisplayVrrLabel: "VRR (Adaptive Sync)"
    readonly property string settingsDisplayVrrOff: tr("Off", "Desactivado")
    readonly property string settingsDisplayVrrFullscreen: tr("Fullscreen", "Pantalla completa")
    readonly property string settingsDisplayVrrAlways: tr("Always", "Siempre")
    readonly property string settingsDisplayHdrLabel: tr("HDR (High Dynamic Range)", "HDR (Alto rango dinámico)")
    readonly property string settingsDisplayHdrDesc: tr("Enables SDR white brightness tuning", "Habilita el ajuste de brillo blanco SDR")
    readonly property string settingsDisplaySdrWhiteLabel: tr("SDR white level (sdr_white)", "Nivel blanco SDR (sdr_white)")

    // Settings — Shortcuts & Autostart tab (Phase 4)
    readonly property string settingsSectionKeybinds: tr("Umbriel Shortcuts", "Atajos de Umbriel")
    readonly property string settingsKbFilterPlaceholder: tr("Filter shortcut...", "Filtrar atajo...")
    readonly property string settingsKbNewBtn: tr("New", "Nuevo")
    readonly property string settingsKbEditBtn: tr("Edit", "Editar")
    readonly property string settingsKbDeleteBtn: tr("Delete", "Eliminar")
    readonly property string settingsKbSaveBtn: tr("Save", "Guardar")
    readonly property string settingsKbClearBtn: tr("Clear", "Limpiar")
    readonly property string settingsKbRecordPrompt: tr("Press a key combination… · Esc to cancel", "Presioná una combinación… · Esc para cancelar")
    readonly property string settingsKbTitlePlaceholder: tr("Shortcut title (optional)...", "Título del atajo (opcional)...")
    readonly property string settingsKbActionPlaceholder: tr("Action or command (e.g. spawn kitty)...", "Acción o comando (ej. spawn kitty)...")
    readonly property string settingsKbConflictInlinePrefix: tr("Shortcut already used by:", "Atajo en uso por:")
    readonly property string settingsKbConflictInlineSuffix: tr("Press another combination.", "Presioná otra combinación.")
    readonly property string settingsKbXkbConflictPrefix: tr("XKB layout switch", "Cambio de distribución XKB")
    readonly property string settingsSectionAutostart: tr("Autostart", "Inicio automático")
    readonly property string settingsAutostartAddBtn: tr("Add command", "Agregar comando")
    readonly property string settingsAutostartPlaceholder: tr("Command on login (e.g. wl-paste ...)", "Comando al iniciar sesión (ej. wl-paste ...)")

    // Network & Bluetooth
    readonly property string networkTitle: tr("Network", "Red")
    readonly property string networkWifiListHeader: tr("Wi-Fi Networks", "Redes Wi-Fi")
    readonly property string networkWifiDisabled: tr("Wi-Fi disabled", "Wi-Fi desactivado")
    readonly property string networkEthernet: tr("Wired", "Cable")
    readonly property string networkWifi: "Wi-Fi"
    readonly property string networkDisconnected: tr("Disconnected", "Sin conexión")
    readonly property string networkScanning: tr("Scanning...", "Buscando...")
    readonly property string networkConnect: tr("Connect", "Conectar")
    readonly property string networkDisconnect: tr("Disconnect", "Desconectar")
    readonly property string networkPasswordPlaceholder: tr("Network password", "Contraseña de la red")
    readonly property string networkNoWifi: tr("No networks found", "No se encontraron redes")
    readonly property string networkUnavailable: tr("NetworkManager unavailable", "NetworkManager no disponible")

    readonly property string bluetoothTitle: "Bluetooth"
    readonly property string bluetoothDevicesHeader: tr("Devices", "Dispositivos")
    readonly property string bluetoothConnected: tr("Connected", "Conectado")
    readonly property string bluetoothPaired: tr("Paired", "Emparejado")
    readonly property string bluetoothDisabled: tr("Bluetooth disabled", "Bluetooth desactivado")
    readonly property string bluetoothShowUnnamed: tr("Show unnamed", "Mostrar sin nombre")
    readonly property string bluetoothHideUnnamed: tr("Hide unnamed", "Ocultar sin nombre")
    readonly property string bluetoothOn: tr("On", "Activo")
    readonly property string bluetoothOff: tr("Off", "Apagado")
    readonly property string bluetoothScanning: tr("Scanning...", "Buscando...")
    readonly property string bluetoothDisconnect: tr("Disconnect", "Desconectar")
    readonly property string bluetoothEmpty: tr("No devices", "Sin dispositivos")
    readonly property string bluetoothUnavailable: tr("Bluetooth unavailable", "Bluetooth no disponible")

    // Session and power
    readonly property string sessionLock: tr("Lock", "Bloquear")
    readonly property string sessionSuspend: tr("Suspend", "Suspender")
    readonly property string sessionReboot: tr("Reboot", "Reiniciar")
    readonly property string sessionShutdown: tr("Shut down", "Apagar")
    readonly property string sessionConfirm: tr("Confirm?", "¿Confirmar?")
    readonly property string sessionCancel: tr("Cancel", "Cancelar")
    readonly property string sessionConfirmAction: tr("Confirm", "Confirmar")
    readonly property string sessionConfirmReboot: tr("Reboot this computer?", "¿Reiniciar el equipo?")
    readonly property string sessionConfirmShutdown: tr("Shut down this computer?", "¿Apagar el equipo?")

    // Screen capture (Snipping tool)
    readonly property string captureModeArea: tr("Area", "Área")
    readonly property string captureModeWindow: tr("Window", "Ventana")
    readonly property string captureModeScreen: tr("Screen", "Pantalla")
    readonly property string captureCopyShort: tr("Copy", "Copiar")
    readonly property string captureSaveShort: tr("Save", "Guardar")
    readonly property string captureAppName: tr("Screenshots", "Capturas")
    readonly property string captureReadyTitle: tr("Screenshot ready", "Captura lista")
    readonly property string captureCopiedBody: tr("Copied to clipboard", "Copiada al portapapeles")
    readonly property string captureSavedBody: tr("Saved to Screenshots (click to open)", "Guardada en Capturas (clic para abrir)")
    readonly property string captureBothBody: tr("Copied and saved to Screenshots (click to open)", "Copiada y guardada en Capturas (clic para abrir)")
    readonly property string captureErrorTitle: tr("Capture error", "Error de captura")
    readonly property string captureMissingGrim: tr("Install grim to take screenshots", "Instalá grim para capturar la pantalla")
    readonly property string captureFailedBody: tr("Could not complete capture", "No se pudo completar la captura")
    readonly property string captureCountdownPrefix: tr("Capturing in", "Capturando en")

    // Screen Recorder (CapturePopover & TopBar Island 2)
    readonly property string captureTabShot: tr("Screenshot", "Captura")
    readonly property string captureTabRecord: tr("Record", "Grabar")
    readonly property string recorderQualityLabel: tr("Quality", "Calidad")
    readonly property string recorderQualityUltra: tr("Native", "Nativa")
    readonly property string recorderQualityHigh: "1080p"
    readonly property string recorderQualityCompact: "720p"
    readonly property string recorderFpsLabel: "FPS"
    readonly property string recorderFpsMax: tr("Max", "Máx")
    readonly property string recorderAreaLabel: tr("Area", "Área")
    readonly property string recorderAreaScreen: tr("Screen", "Pantalla")
    readonly property string recorderAreaRegion: tr("Region", "Región")
    readonly property string recorderAudioLabel: "Audio"
    readonly property string recorderAudioSystem: tr("System", "Sistema")
    readonly property string recorderAudioMic: tr("Microphone", "Micrófono")
    readonly property string recorderStartBtn: tr("Start recording", "Iniciar grabación")
    readonly property string recorderStopBtn: tr("Stop recording", "Detener grabación")
    readonly property string recorderNoSlurpHint: tr("Install slurp to record a region", "Instalá slurp para grabar región")
    readonly property string recorderNotifApp: tr("Recording", "Grabación")
    readonly property string recorderSavedTitle: tr("Recording saved", "Grabación guardada")
    readonly property string recorderErrorTitle: tr("Recording error", "Error de grabación")

    // Weather & Calendar
    readonly property string weatherDefaultCity: ""
    readonly property string weatherForecastTitle: tr("Next hours", "Próximas horas")
    readonly property string weatherFeelsLike: tr("FL", "ST")
    readonly property string weatherLoading: tr("Updating...", "Actualizando...")
    readonly property string weatherOffline: tr("Weather offline", "Sin conexión al clima")
    readonly property string weatherClear: tr("Clear", "Despejado")
    readonly property string weatherPartlyCloudy: tr("Partly cloudy", "Parcialmente nublado")
    readonly property string weatherCloudy: tr("Cloudy", "Nublado")
    readonly property string weatherFog: tr("Fog", "Niebla")
    readonly property string weatherDrizzle: tr("Drizzle", "Llovizna")
    readonly property string weatherRain: tr("Rain", "Lluvia")
    readonly property string weatherSnow: tr("Snow", "Nieve")
    readonly property string weatherStorm: tr("Thunderstorm", "Tormenta")
    readonly property string calendarToday: tr("Today", "Hoy")
    readonly property var calendarWeekdays: isSpanish
        ? ["L", "M", "X", "J", "V", "S", "D"]
        : ["M", "T", "W", "T", "F", "S", "S"]
    readonly property var fullMonths: isSpanish
        ? [
            "Enero", "Febrero", "Marzo", "Abril", "Mayo", "Junio",
            "Julio", "Agosto", "Septiembre", "Octubre", "Noviembre", "Diciembre"
        ]
        : [
            "January", "February", "March", "April", "May", "June",
            "July", "August", "September", "October", "November", "December"
        ]

    // Localized short calendar labels
    readonly property var weekdays: isSpanish
        ? ["dom", "lun", "mar", "mié", "jue", "vie", "sáb"]
        : ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
    readonly property var months: isSpanish
        ? [
            "ene", "feb", "mar", "abr", "may", "jun",
            "jul", "ago", "sep", "oct", "nov", "dic"
        ]
        : [
            "Jan", "Feb", "Mar", "Apr", "May", "Jun",
            "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"
        ]

    function padTwo(value) {
        return value < 10 ? ("0" + value) : String(value);
    }

    function formatTime(date, use24h) {
        if (!date || isNaN(date.getTime())) {
            return "";
        }
        const h24 = date.getHours();
        const mins = padTwo(date.getMinutes());
        if (use24h === false) {
            const suffix = h24 >= 12 ? " PM" : " AM";
            const h12 = (h24 % 12) === 0 ? 12 : (h24 % 12);
            return h12 + ":" + mins + suffix;
        }
        return padTwo(h24) + ":" + mins;
    }

    // MPRIS Media Player
    readonly property string mediaPlayerFallbackApp: tr("Media", "Multimedia")
    readonly property string mediaPlayerNoTrack: tr("Nothing playing", "Sin reproducción")

    // System Monitor (TopBar & SystemMonitorPopover)
    readonly property string monitorTitle: tr("System Monitor", "Monitor del sistema")
    readonly property string monitorBarToggleLabel: tr("Live metrics in top bar", "Métricas en vivo en la barra")
    readonly property string monitorBarToggleDesc: tr("Show CPU, temperature, RAM, and network speed", "Mostrar CPU, temperatura, RAM y velocidad de red")
    readonly property string monitorCpu: tr("CPU", "CPU")
    readonly property string monitorMemory: tr("Memory", "Memoria")
    readonly property string monitorTemperature: tr("Temperature", "Temperatura")
    readonly property string monitorNetwork: tr("Network", "Red")
    readonly property string monitorDownload: tr("Download", "Bajada")
    readonly property string monitorUpload: tr("Upload", "Subida")
    readonly property string monitorTopProcesses: tr("Active processes", "Procesos activos")
    readonly property string monitorThreads: tr("threads", "hilos")
    readonly property string monitorBattery: tr("Battery", "Batería")
    readonly property string monitorBatteryCharging: tr("Charging", "Cargando")
    readonly property string monitorBatteryDischarging: tr("On battery", "En batería")
    readonly property string monitorBatteryFull: tr("Full", "Completa")
    readonly property string monitorBatteryPlugged: tr("Plugged in", "Conectada")

    function formatShortDate(date) {
        if (!date || isNaN(date.getTime())) {
            return "";
        }
        return weekdays[date.getDay()] + " " + date.getDate() + " " + months[date.getMonth()];
    }

    function formatClock(date) {
        if (!date || isNaN(date.getTime())) {
            return "";
        }
        return formatShortDate(date) + " · " + formatTime(date);
    }
}
