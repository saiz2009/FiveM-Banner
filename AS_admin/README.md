# AS_admin

Panel de administración completo para FiveM. Standalone, con bridge automático
para **ESX / QBCore / Qbox** y para los inventarios **`ox_inventory`,
`qb-inventory`, `origen_inventory`, `quasar-inventory` y `qs-inventory`**.

Se abre con el comando `/AS_adminmenu` (y por defecto con la tecla **F6**).
Solo pueden usarlo los admins, nunca jugadores normales.

---

## 1. Instalación

1. Copia la carpeta `AS_admin/` dentro de `resources/` de tu servidor FiveM.
2. Añade al `server.cfg`:
   ```cfg
   ensure AS_admin
   ```
3. Autoriza tu cuenta como admin de una de estas tres formas (cualquiera
   vale, no hace falta hacer las tres):

   **A) Permiso ACE (recomendado, funciona sin framework)**
   ```cfg
   add_ace identifier.license:TU_LICENSE AS_admin allow
   ```

   **B) Lista manual en `config.lua`**
   ```lua
   Config.Admins = {
       'license:xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx',
       'steam:110000100000000',
       'discord:000000000000000000',
   }
   ```

   **C) Grupo del framework** (ESX / QBCore / Qbox)
   Si tu grupo es `admin`, `superadmin`, `god` o `owner`, te detecta
   automáticamente. Puedes ampliarlo en `Config.AdminGroups`.

4. Reinicia el servidor o ejecuta `refresh; ensure AS_admin` en la consola.

## 2. Uso

- Comando: `/AS_adminmenu`
- Tecla por defecto: `F6` (cada jugador puede rebindear desde *FiveM → Ajustes
  → Teclas → FiveM → Abrir panel AS_admin*).
- Si no eres admin, el comando no hace nada y te manda un mensaje rojo en el
  chat.

### Tabs del panel

| Tab | Qué hace |
|---|---|
| **Jugadores** | Lista con ID, nombre, personaje, identifier, grupo, ping. Acciones por fila: TP a él, Traer, Revivir, Curar, Freeze, Unfreeze, Spectate, Inventario, Kick. |
| **Mi admin** | Noclip invisible (WASD + Space/Q, Shift=rápido, Ctrl=lento), Godmode, TP a coords, TP al waypoint, revivir/curar self, revivir a todos, reparar/borrar mi vehículo. |
| **Vehículos** | Spawn por nombre exacto o rejilla con categorías (coches, motos, deportivos, súper, offroad, policía, militar, helicópteros, aviones, barcos). La lista vive en `html/vehicles.json` y es libremente ampliable. |
| **Armas** | Dar cualquier arma a cualquier jugador con su munición, atajos rápidos para las más comunes, quitar todas. |
| **Dinero** | Dar/quitar `cash`, `bank`, `black_money` o cualquier cuenta definida en `Config.MoneyAccounts`. |
| **Items** | Dar/quitar cualquier item por su nombre exacto. |
| **Inventarios** | Abre el inventario del target usando el export nativo del inventario detectado. Si falla, muestra la lista en una tabla dentro del propio panel. |
| **Mundo** | Cambiar el clima y la hora para todo el servidor. |
| **Logs** | Logs del servidor filtrables por categoría y texto, con persistencia a fichero. |
| **Anuncio** | Mensaje global al chat y mensajes privados (DM) a un jugador concreto. |

## 3. Sistema de logs

Todos los logs se almacenan en memoria (máx. `Config.Logs.maxInMemory`) y se
persisten a `as_admin_logs.json` dentro de la propia carpeta del recurso.

### Desde otro script

Cualquier otro script puede enviar logs con:

```lua
-- Server-side
TriggerEvent('AS_admin:log', {
    category = 'robbery',                 -- 'admin' | 'kill' | 'robbery' | 'money' | 'item' | 'connect' | 'chat' | cualquier string
    msg      = ('Jugador %s robó la tienda Rob\'s Liquor'):format(src),
    player   = src,                       -- opcional
})
```

Además, `AS_admin` escucha por defecto estos eventos habituales:

- `baseevents:onPlayerDied` / `baseevents:onPlayerKilled`
- `hospital:server:SetDeathStatus` (QBCore)
- `playerJoining` / `playerDropped`

Si tu script de robos/tiendas/casas no dispara `AS_admin:log`, basta con
añadir una línea como la del ejemplo en sus eventos clave.

## 4. Compatibilidad

### Frameworks

El bridge en `server/inventory.lua` detecta automáticamente:

- **ESX** (`es_extended`) — usa `getSharedObject`, `addMoney`,
  `addAccountMoney`, `addInventoryItem`, etc.
- **QBCore** (`qb-core`) — usa `QBCore.Functions.GetPlayer` y los métodos
  `Functions.AddMoney / AddItem / RemoveItem`.
- **Qbox** (`qbx_core`) — igual que QBCore pero vía exports.
- **Standalone** — si no hay framework, solo se desactivan las acciones de
  dinero/items de framework; el resto (TP, revivir, freeze, noclip, spectate,
  spawn de vehículos, logs, anuncios, armas, weather/time) siguen funcionando.

Puedes forzar el framework con `Config.Framework = 'esx' | 'qb' | 'qbox' | 'standalone'`.

### Inventarios

El bridge detecta automáticamente (en este orden):

1. `ox_inventory`
2. `origen_inventory`
3. `qs-inventory`
4. `quasar-inventory`
5. `qb-inventory`
6. Fallback al framework

Puedes forzar el inventario con `Config.Inventory`.

> Si alguna versión de tu inventario tiene los exports cambiados, el bridge
> usa `pcall` en cada llamada para no romper el script. Si algún export no
> funciona, ajusta las llamadas correspondientes en `server/inventory.lua`.

## 5. Personalización

- **Colores** — `config.lua → Config.UI.theme`. El CSS usa variables (`--primary`,
  `--bg`, `--panel`, etc.) si quieres cambiarlo a fondo en `html/style.css`.
- **Tecla de apertura** — `Config.Keybind` (por defecto `F6`).
- **Nombre del comando** — `Config.Command` (por defecto `AS_adminmenu`).
- **Vehículos del panel** — `html/vehicles.json`, añade todos los que quieras
  con sus categorías.
- **Cuentas de dinero visibles** — `Config.MoneyAccounts`.

## 6. Notas de seguridad

- Todos los callbacks del cliente al servidor pasan por el evento
  `AS_admin:cb`, que comprueba `IsAdmin(source)` en cada llamada. Aunque un
  jugador consiga disparar el evento manualmente, el servidor lo rechaza.
- El comando `/AS_adminmenu` rechaza a los no-admin con un mensaje en chat,
  NO abre la UI.
- `AS_admin:log` sí es un evento `RegisterNetEvent` (sin check de admin) para
  que cualquier script pueda enviar logs. Si prefieres cerrarlo, cambia el
  `RegisterNetEvent('AS_admin:log', ...)` por `AddEventHandler(...)` en
  `server/logs.lua` y llámalo solo desde server-side con `TriggerEvent`.
