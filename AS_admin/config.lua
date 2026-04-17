Config = {}

-- ============================================================
-- AS_admin - Configuración principal
-- ============================================================

-- Nombre del comando para abrir el panel (por defecto /AS_adminmenu)
Config.Command = 'AS_adminmenu'

-- Tecla por defecto para abrir el panel (puede cambiarla cada admin en ajustes del cliente FiveM)
-- Keymap: https://docs.fivem.net/docs/game-references/input-mapper-parameter-ids/keyboard/
Config.Keybind = 'F6'

-- ============================================================
-- Permisos de administrador
-- ============================================================
-- El script comprueba permisos de admin de TRES maneras (en orden):
--   1) Permiso ACE "AS_admin" (ej: add_ace identifier.license:xxxx AS_admin allow)
--   2) Identifier incluido en Config.Admins (license:, steam:, discord:, etc.)
--   3) Si el framework detectado tiene su propio sistema de grupos, se usa el grupo de abajo
Config.AcePermission = 'AS_admin'

-- Lista manual de admins. Acepta cualquier tipo de identifier (license:, steam:, discord:, fivem:, xbl:)
Config.Admins = {
    -- 'license:xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx',
    -- 'steam:110000100000000',
    -- 'discord:000000000000000000',
}

-- Grupos considerados admin en los frameworks compatibles (ESX / QBCore / Qbox)
Config.AdminGroups = {
    ['admin']       = true,
    ['superadmin']  = true,
    ['god']         = true,
    ['owner']       = true,
}

-- ============================================================
-- Detección de framework e inventario
-- ============================================================
-- 'auto' intenta detectar qb-core, es_extended, qbox, ox_core...
-- Puedes forzar un valor: 'esx', 'qb', 'qbox', 'standalone'
Config.Framework = 'auto'

-- 'auto' detecta ox_inventory, qb-inventory, origen_inventory, quasar-inventory
-- Puedes forzar: 'ox_inventory', 'qb-inventory', 'origen_inventory', 'quasar-inventory', 'standalone'
Config.Inventory = 'auto'

-- ============================================================
-- Dinero
-- ============================================================
-- Cuentas que aparecerán en el panel de money (la bridge intenta adaptarlas a cada framework)
Config.MoneyAccounts = {
    { id = 'cash',   label = 'Cash'        },
    { id = 'bank',   label = 'Banco'       },
    { id = 'black_money', label = 'Dinero sucio' },
}

-- ============================================================
-- Logs
-- ============================================================
Config.Logs = {
    -- Guardar logs en disco dentro de la carpeta del recurso
    saveToFile = true,
    -- Nombre del fichero
    file = 'as_admin_logs.json',
    -- Máximo de logs en memoria que se envían al panel
    maxInMemory = 500,
    -- Categorías que se muestran por defecto en el panel
    categories = {
        'admin',     -- acciones hechas desde el propio AS_admin
        'kill',      -- muertes / PvP
        'robbery',   -- robos (casas, tiendas, bancos)
        'money',     -- transacciones importantes
        'item',      -- dar/quitar items desde admin
        'connect',   -- conexiones/desconexiones
        'chat',      -- comandos /me, reports, etc.
    },
}

-- ============================================================
-- Vehículos predefinidos para el panel (además del spawn por nombre exacto).
-- Se complementa con html/vehicles.json que puedes ampliar libremente.
-- ============================================================
Config.VehicleCategories = {
    'coches', 'motos', 'deportivos', 'super', 'offroad',
    'policia', 'militar', 'helicopteros', 'aviones', 'barcos',
}

-- ============================================================
-- UI
-- ============================================================
Config.UI = {
    -- Texto de cabecera
    title = 'AS_admin',
    subtitle = 'Panel de administración',
    -- Tema de colores (rojo / negro brillante)
    theme = {
        primary   = '#ff1e1e',
        primaryHi = '#ff4d4d',
        bgDark    = '#0a0a0a',
        bgPanel   = '#141414',
        stroke    = '#2a0000',
        text      = '#f2f2f2',
        muted     = '#9b9b9b',
        success   = '#22c55e',
        warning   = '#f59e0b',
        danger    = '#ef4444',
    },
}
