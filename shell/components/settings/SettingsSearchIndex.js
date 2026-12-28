.pragma library

var ITEMS = [
    // System (Hardware)
    { id: "hw-cpu", titleEn: "Processor (CPU)", titleEs: "Procesador (CPU)", descEn: "CPU model, cores, threads, and max frequency", descEs: "Modelo de CPU, núcleos, hilos y frecuencia máxima", tabId: "system", tabEn: "System", tabEs: "Sistema", keywords: "hardware cpu processor procesador ryzen intel cores threads nucleos hilos ghz frequency frecuencia" },
    { id: "hw-gpu", titleEn: "Graphics (GPU)", titleEs: "Gráficos (GPU)", descEn: "Graphics card, total VRAM, and Mesa version", descEs: "Tarjeta gráfica, VRAM total y versión de Mesa", tabId: "system", tabEn: "System", tabEs: "Sistema", keywords: "hardware gpu graphics graficos video radeon nvidia intel vram mesa opengl vulkan" },
    { id: "hw-ram", titleEn: "Memory (RAM)", titleEs: "Memoria (RAM)", descEn: "Total memory, usable RAM, and Swap status", descEs: "Memoria total, utilizable y estado de Swap", tabId: "system", tabEn: "System", tabEs: "Sistema", keywords: "hardware ram memory memoria swap gib gb" },
    { id: "hw-board", titleEn: "Motherboard & BIOS", titleEs: "Placa base y BIOS", descEn: "Vendor, motherboard model, and BIOS version", descEs: "Fabricante, modelo de motherboard y versión de BIOS", tabId: "system", tabEn: "System", tabEs: "Sistema", keywords: "hardware motherboard placa base bios dmi asus msi gigabyte" },
    { id: "hw-storage", titleEn: "Storage", titleEs: "Almacenamiento", descEn: "Physical NVMe/SATA drives and root partition usage", descEs: "Discos físicos NVMe/SATA y uso de partición raíz", tabId: "system", tabEn: "System", tabEs: "Sistema", keywords: "hardware disk storage disco almacenamiento ssd nvme sata space root espacio raiz" },
    { id: "hw-display", titleEn: "Active Display", titleEs: "Pantalla activa", descEn: "Connector, resolution, refresh rate, VRR, and HDR", descEs: "Conector, resolución, tasa de refresco, VRR y HDR", tabId: "system", tabEn: "System", tabEs: "Sistema", keywords: "hardware display screen monitor pantalla resolucion resolution hz dp hdmi" },

    // Appearance
    { id: "app-theme", titleEn: "Light / Dark Theme", titleEs: "Tema Claro / Oscuro", descEn: "Toggle Ceramic Coral palette and desktop app color scheme", descEs: "Alterna la paleta Cerámica Coral y el tema de aplicaciones del escritorio", tabId: "appearance", tabEn: "Appearance", tabEs: "Apariencia", keywords: "theme tema light dark claro oscuro mode modo appearance apariencia colors colores ceramic ceramica coral" },
    { id: "app-wallpaper", titleEn: "Wallpaper", titleEs: "Fondo de pantalla", descEn: "Pick the desktop and lock screen background", descEs: "Elegí el fondo del escritorio y de la pantalla de bloqueo", tabId: "appearance", tabEn: "Appearance", tabEs: "Apariencia", keywords: "wallpaper fondo pantalla background image imagen foto picture desktop escritorio" },
    { id: "app-motion", titleEn: "Animation Speed", titleEs: "Velocidad de animaciones", descEn: "Adjust transition speed from slow to instant", descEs: "Ajustá la rapidez de transiciones y controles", tabId: "appearance", tabEn: "Appearance", tabEs: "Apariencia", keywords: "animations motion animaciones cinetica speed velocidad slow lento fast rapido instant instantaneo plasma smoothness fluidez" },
    { id: "app-gtk", titleEn: "GTK3 / GTK4 Theme", titleEs: "Tema GTK3 / GTK4", descEn: "GTK theme and color-scheme sync for desktop apps", descEs: "Sincronización de tema GTK y esquema de color en apps", tabId: "appearance", tabEn: "Appearance", tabEs: "Apariencia", keywords: "gtk gtk3 gtk4 theme tema apps aplicaciones adwaita firefox" },
    { id: "app-cursor", titleEn: "Cursor Theme & Size", titleEs: "Pack y tamaño de cursor", descEn: "Pointer theme and size (24 px / 32 px)", descEs: "Tema de puntero y tamaño (24 px / 32 px)", tabId: "appearance", tabEn: "Appearance", tabEs: "Apariencia", keywords: "cursor pointer mouse puntero size tamano 24px 32px bibata" },
    { id: "app-qt", titleEn: "Qt Sync (qt6ct)", titleEs: "Sincronización Qt (qt6ct)", descEn: "Ceramic Coral palette and Fusion/Breeze style for Qt apps", descEs: "Paleta Cerámica Coral y estilo Fusion/Breeze para apps Qt", tabId: "appearance", tabEn: "Appearance", tabEs: "Apariencia", keywords: "qt qt5 qt6 qt6ct fusion breeze palette paleta ceramic ceramica coral" },

    // Typography
    { id: "typo-ui", titleEn: "Interface Font", titleEs: "Fuente de interfaz", descEn: "Primary UI font family for kj-shell, GTK, and Qt", descEs: "Familia tipográfica principal de kj-shell, GTK y Qt", tabId: "typography", tabEn: "Typography", tabEs: "Tipografía", keywords: "font typography fuente tipografia ui interface interfaz ibm plex sans inter" },
    { id: "typo-mono", titleEn: "Monospace Font", titleEs: "Fuente monoespaciada", descEn: "Monospace font family for commands and technical blocks", descEs: "Familia monoespaciada para comandos y bloques técnicos", tabId: "typography", tabEn: "Typography", tabEs: "Tipografía", keywords: "font monospace mono fuente monoespaciada code codigo jetbrains fira" },
    { id: "typo-scale", titleEn: "Font Scale", titleEs: "Escala tipográfica", descEn: "Base text scale (90%, 100%, 110%)", descEs: "Tamaño base de texto (90%, 100%, 110%)", tabId: "typography", tabEn: "Typography", tabEs: "Tipografía", keywords: "scale size text escala tamano texto 90 100 110 zoom" },
    { id: "typo-render", titleEn: "Glyph Rendering", titleEs: "Renderizado de glifos", descEn: "Native 1:1 (NativeRendering) or Qt Smoothing", descEs: "Nativo 1:1 (NativeRendering) o Suavizado Qt", tabId: "typography", tabEn: "Typography", tabEs: "Tipografía", keywords: "rendering glyphs renderizado glifos antialiasing subpixel native nativo qt" },

    // Display
    { id: "disp-res", titleEn: "Display Resolution", titleEs: "Resolución de pantalla", descEn: "Resolution modes reported by Umbriel", descEs: "Modos de resolución reportados por Umbriel", tabId: "display", tabEn: "Display", tabEs: "Pantalla", keywords: "resolution display resolucion pantalla 2560 1440 1920 1080 qhd monitor" },
    { id: "disp-hz", titleEn: "Refresh Rate (Hz)", titleEs: "Tasa de refresco (Hz)", descEn: "Monitor refresh frequency", descEs: "Frecuencia de actualización del monitor", tabId: "display", tabEn: "Display", tabEs: "Pantalla", keywords: "refresh rate tasa refresco hz 180 144 120 60 frequency frecuencia fps" },
    { id: "disp-scale", titleEn: "Output Scale", titleEs: "Escala de salida", descEn: "HiDPI scaling factor (1x, 1.25x, 1.5x, 2x)", descEs: "Factor de escalado HiDPI (1×, 1.25×, 1.5×, 2×)", tabId: "display", tabEn: "Display", tabEs: "Pantalla", keywords: "scale output escala salida hidpi dpi 1.25 1.5 2x zoom display pantalla" },
    { id: "disp-transform", titleEn: "Display Rotation", titleEs: "Rotación de pantalla", descEn: "Normal, 90°, 180°, or 270° orientation", descEs: "Orientación Normal, 90°, 180° o 270°", tabId: "display", tabEn: "Display", tabEs: "Pantalla", keywords: "rotation rotacion transform orientation vertical 90 180 270" },
    { id: "disp-vrr", titleEn: "VRR (Adaptive Sync)", titleEs: "VRR (Adaptive Sync)", descEn: "Adaptive sync mode (Off, Fullscreen, Always)", descEs: "Sincronización adaptativa (Desactivado, Pantalla completa, Siempre)", tabId: "display", tabEn: "Display", tabEs: "Pantalla", keywords: "vrr adaptive sync freesync gsync tearing" },
    { id: "disp-hdr", titleEn: "HDR (High Dynamic Range)", titleEs: "HDR (Alto rango dinámico)", descEn: "Enable HDR and SDR white brightness tuning", descEs: "Activa HDR y habilita el ajuste de brillo blanco SDR", tabId: "display", tabEn: "Display", tabEs: "Pantalla", keywords: "hdr high dynamic range alto rango dinamico color brightness brillo" },
    { id: "disp-sdr", titleEn: "SDR White Level (sdr_white)", titleEs: "Nivel blanco SDR (sdr_white)", descEn: "SDR reference luminance in nits (80–400 nits)", descEs: "Luminancia de referencia SDR en nits (80–400 nits)", tabId: "display", tabEn: "Display", tabEs: "Pantalla", keywords: "sdr sdr_white nits brightness white brillo blanco hdr" },

    // Keyboard & Input
    { id: "inp-layouts", titleEn: "Keyboard Layouts", titleEs: "Distribuciones de teclado", descEn: "Active XKB layouts (latam, es, us) and primary order", descEs: "Layouts XKB activos (latam, es, us) y orden principal", tabId: "input", tabEn: "Keyboard & Input", tabEs: "Teclado y entrada", keywords: "keyboard teclado layout distribucion xkb latam es us language idioma" },
    { id: "inp-variant", titleEn: "Keyboard Variant", titleEs: "Variante de teclado", descEn: "XKB variant for primary layout (deadtilde, intl, etc.)", descEs: "Variante XKB de la distribución principal (deadtilde, intl, etc.)", tabId: "input", tabEn: "Keyboard & Input", tabEs: "Teclado y entrada", keywords: "variant variante keyboard teclado deadtilde intl nodeadkeys accents acentos" },
    { id: "inp-toggle", titleEn: "Layout Switch Shortcut", titleEs: "Atajo de conmutación de idioma", descEn: "XKB key combination to toggle layouts (Alt+Shift, Super+Space)", descEs: "Combinación XKB para alternar layouts (Alt+Shift, Super+Espacio)", tabId: "input", tabEn: "Keyboard & Input", tabEs: "Teclado y entrada", keywords: "toggle switch conmutacion language idioma keyboard teclado alt shift super space espacio" },
    { id: "inp-repeat", titleEn: "Key Repeat", titleEs: "Repetición de teclas", descEn: "Repeat delay (ms) and repeat rate (cps)", descEs: "Retardo (ms) y tasa de repetición (cps)", tabId: "input", tabEn: "Keyboard & Input", tabEs: "Teclado y entrada", keywords: "repeat delay rate repeticion retardo tasa ms cps keyboard teclado speed velocidad" },
    { id: "inp-mouse-sens", titleEn: "Mouse Sensitivity", titleEs: "Sensibilidad del mouse", descEn: "Pointer speed (-1.0 to +1.0)", descEs: "Velocidad del puntero (-1.0 a +1.0)", tabId: "input", tabEn: "Keyboard & Input", tabEs: "Teclado y entrada", keywords: "mouse raton pointer puntero sensitivity sensibilidad speed velocidad dpi" },
    { id: "inp-mouse-accel", titleEn: "Mouse Acceleration Profile", titleEs: "Perfil de aceleración del mouse", descEn: "Flat or Adaptive acceleration curve", descEs: "Curva Plana (flat) o Adaptativa (adaptive)", tabId: "input", tabEn: "Keyboard & Input", tabEs: "Teclado y entrada", keywords: "mouse acceleration aceleracion flat plana adaptive adaptativa" },
    { id: "inp-mouse-scroll", titleEn: "Natural Scrolling & Left-Handed", titleEs: "Desplazamiento natural y zurdo", descEn: "Invert scroll direction and left-handed buttons", descEs: "Invertir dirección del scroll y botones para zurdos", tabId: "input", tabEn: "Keyboard & Input", tabEs: "Teclado y entrada", keywords: "scroll scrolling desplazamiento natural wheel rueda left handed zurdo buttons mouse" },

    // Sound
    { id: "snd-output", titleEn: "Audio Output & Devices", titleEs: "Salida y dispositivos de audio", descEn: "Switch PipeWire output devices (speakers, Bluetooth, HDMI), volume, and mute", descEs: "Elegir dispositivo de salida PipeWire (parlantes, Bluetooth, HDMI), volumen y silencio", tabId: "sound", tabEn: "Sound", tabEs: "Sonido", keywords: "sound audio sonido volumen volume mute silenciar pipewire speaker parlante bluetooth hdmi output salida device dispositivo" },
    { id: "snd-apps", titleEn: "Per-App Audio Mixer", titleEs: "Mezclador por aplicación", descEn: "Adjust individual app volume, mute, and output device routing", descEs: "Ajustar volumen, silencio y dispositivo de salida de cada aplicación", tabId: "sound", tabEn: "Sound", tabEs: "Sonido", keywords: "sound audio sonido mixer mezclador apps aplicaciones per app volumen volume route routing salida firefox spotify" },
    { id: "snd-system", titleEn: "System Sounds", titleEs: "Sonidos del sistema", descEn: "Enable or preview lo-fi cues for screenshots, recording, and notifications", descEs: "Activar o probar sonidos lo-fi de captura, grabación y notificaciones", tabId: "sound", tabEn: "Sound", tabEs: "Sonido", keywords: "sound audio sonido system sistema lofi shutter captura grabacion recording notifications notificaciones alert alerta preview probar" },

    // Bar & Weather
    { id: "shell-city", titleEn: "Weather City", titleEs: "Ciudad del clima", descEn: "Open-Meteo location via city search", descEs: "Ubicación Open-Meteo por búsqueda de ciudad", tabId: "shell", tabEn: "Bar & Weather", tabEs: "Barra y clima", keywords: "weather clima city ciudad location ubicacion open-meteo temperature temperatura" },
    { id: "shell-unit", titleEn: "Temperature Unit", titleEs: "Unidad de temperatura", descEn: "Celsius (°C) or Fahrenheit (°F)", descEs: "Grados Celsius (°C) o Fahrenheit (°F)", tabId: "shell", tabEn: "Bar & Weather", tabEs: "Barra y clima", keywords: "celsius fahrenheit unit unidad temperature temperatura degrees grados weather clima" },
    { id: "shell-refresh", titleEn: "Weather Background Refresh", titleEs: "Actualización pasiva del clima", descEn: "Refresh interval (15, 30, or 60 min)", descEs: "Intervalo de refresco (15, 30 o 60 min)", tabId: "shell", tabEn: "Bar & Weather", tabEs: "Barra y clima", keywords: "refresh update actualizacion refresco interval intervalo weather clima minutes minutos" },
    { id: "shell-clock", titleEn: "Clock Format (24h / 12h)", titleEs: "Formato de reloj (24h / 12h)", descEn: "24-hour or AM/PM clock in Center Island", descEs: "Reloj de 24 horas o AM/PM en la Isla Central", tabId: "shell", tabEn: "Bar & Weather", tabEs: "Barra y clima", keywords: "clock time format reloj hora formato 24h 12h am pm bar barra" },
    { id: "shell-activewin", titleEn: "Active Window in Island", titleEs: "Ventana activa en la isla", descEn: "Show or hide active app icon and name in TopBar", descEs: "Mostrar u ocultar ícono y nombre de app activa en TopBar", tabId: "shell", tabEn: "Bar & Weather", tabEs: "Barra y clima", keywords: "active window ventana activa bar barra island isla title titulo app" },
    { id: "shell-tray", titleEn: "Visible Tray Limit", titleEs: "Límite visible en bandeja", descEn: "Maximum visible icons in SystemTray (3, 4, or 5)", descEs: "Cantidad máxima de íconos visibles en SystemTray (3, 4 o 5)", tabId: "shell", tabEn: "Bar & Weather", tabEs: "Barra y clima", keywords: "tray systray systemtray bandeja icons iconos bar barra limit limite" },
    { id: "shell-toast", titleEn: "Notification Duration", titleEs: "Duración de notificaciones", descEn: "Visible toast duration (3s, 5s, or 8s)", descEs: "Tiempo visible de los toasts (3s, 5s u 8s)", tabId: "shell", tabEn: "Bar & Weather", tabEs: "Barra y clima", keywords: "notifications notificaciones toast duration duracion seconds segundos alerts alertas" },

    // Power & Idle
    { id: "power-screen-off", titleEn: "Turn Off Display", titleEs: "Apagar pantalla", descEn: "Power off monitors after inactivity (DPMS)", descEs: "Apagar los monitores tras inactividad (DPMS)", tabId: "power", tabEn: "Power", tabEs: "Energía", keywords: "power energia dpms monitor screen pantalla off apagar idle inactividad sleep" },
    { id: "power-lock", titleEn: "Automatic Screen Lock", titleEs: "Bloquear pantalla", descEn: "Lock the Wayland session after inactivity", descEs: "Bloquear la sesión Wayland automáticamente", tabId: "power", tabEn: "Power", tabEs: "Energía", keywords: "power energia lock bloquear screen pantalla idle inactividad session sesion" },
    { id: "power-suspend", titleEn: "Automatic Suspend", titleEs: "Suspender equipo", descEn: "Put the computer to sleep after inactivity", descEs: "Entrar en suspensión tras inactividad", tabId: "power", tabEn: "Power", tabEs: "Energía", keywords: "power energia suspend suspender sleep dormir idle inactividad" },
    { id: "app-auto-theme", titleEn: "Automatic Theme by Time", titleEs: "Cambio automático según la hora", descEn: "Switch automatically between Light and Dark mode", descEs: "Alternar entre modo Claro y Oscuro automáticamente", tabId: "appearance", tabEn: "Appearance", tabEs: "Apariencia", keywords: "theme tema auto automatico schedule horario hora light claro dark oscuro sun moon dia noche" },

    // Shortcuts & Startup
    { id: "kb-shortcuts", titleEn: "Umbriel Shortcuts", titleEs: "Atajos de Umbriel", descEn: "View, edit, record, and delete [keybinds] (Alt+Tab, Super+E, Super+Shift+R, apps)", descEs: "Ver, editar, grabar y eliminar combinaciones en [keybinds] (Alt+Tab, Super+E, Super+Shift+R, apps)", tabId: "shortcuts", tabEn: "Shortcuts & Startup", tabEs: "Atajos e inicio", keywords: "shortcuts keybinds atajos combinaciones keys teclas super print alt tab switcher files archivos super+e record video grabar pantalla recorder super+shift+r" },
    { id: "kb-autostart", titleEn: "Autostart", titleEs: "Inicio automático", descEn: "Commands launched on login under [general].autostart", descEs: "Comandos ejecutados al iniciar sesión en [general].autostart", tabId: "shortcuts", tabEn: "Shortcuts & Startup", tabEs: "Atajos e inicio", keywords: "autostart startup inicio automatico boot arranque session sesion commands comandos" }
];

function _norm(str) {
    return String(str || "")
        .toLowerCase()
        .normalize("NFD")
        .replace(/[\u0300-\u036f]/g, "");
}

function search(rawQuery, localeCode) {
    var clean = _norm(rawQuery).trim();
    if (clean.length === 0) {
        return [];
    }
    var isEs = (localeCode === "es");
    var tokens = clean.split(/\s+/);
    var scored = [];
    for (var i = 0; i < ITEMS.length; ++i) {
        var it = ITEMS[i];
        var title = isEs ? it.titleEs : it.titleEn;
        var description = isEs ? it.descEs : it.descEn;
        var tabLabel = isEs ? it.tabEs : it.tabEn;

        var hayTitle = _norm(title);
        var hayDesc = _norm(description);
        var hayTab = _norm(tabLabel);
        var hayKw = _norm(it.keywords);
        var full = hayTitle + " " + hayDesc + " " + hayTab + " " + hayKw;

        var matchedAll = true;
        var score = 0;
        for (var t = 0; t < tokens.length; ++t) {
            var tok = tokens[t];
            if (full.indexOf(tok) === -1) {
                matchedAll = false;
                break;
            }
            if (hayTitle.indexOf(tok) !== -1) score += 10;
            else if (hayKw.indexOf(tok) !== -1) score += 6;
            else if (hayTab.indexOf(tok) !== -1) score += 4;
            else score += 2;
        }
        if (matchedAll) {
            scored.push({
                item: {
                    id: it.id,
                    title: title,
                    description: description,
                    tabId: it.tabId,
                    tabLabel: tabLabel
                },
                score: score
            });
        }
    }
    scored.sort(function(a, b) { return b.score - a.score; });
    var out = [];
    for (var j = 0; j < scored.length; ++j) {
        out.push(scored[j].item);
    }
    return out;
}
