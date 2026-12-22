# akr_spawn

**English** · [Türkçe okumak için tıklayın](README.tr.md)

Bigrise Technologies · FiveM / QBox · [akr_multicharacter](https://github.com/akrturkiye/akr_multicharacter)

An English and Turkish spawn selector that displays the character's last position, fixed destinations and owned properties on the GTA V in-game map. The server rechecks character ownership and property access when the player confirms.

## QBox server guards for akr_multicharacter

When using `akr_spawn` with `akr_multicharacter`, apply both guards in `qbx_core` once per server. In QBox 1.24.1, `characters.useExternalCharacters = true` hides the built-in menu while its server handlers remain available to clients.

1. **`qbx_core/server/character.lua`** skips registration of the built-in character callbacks and legacy deletion event in external mode. This keeps login on the AKR path, where `ResolveDestination` checks access to the selected location before QBox logs the character in. It also prevents the built-in creation callback from bypassing AKR's age and nationality checks.
2. **`qbx_core/server/player.lua`** registers the separate deletion callback only in built-in mode. This preserves AKR's full-name confirmation. Keep the `DeleteCharacter` server export intact.

Follow the [installation guide for both code changes](https://github.com/akrturkiye/akr_multicharacter/blob/main/README.md#installation). After QBox updates, run [check_core.lua](https://github.com/akrturkiye/akr_multicharacter/blob/main/tests/check_core.lua) again. The guards apply to character management. They require no edits to `akr_spawn`.

## Upgrading from V1.2

Back up your custom settings, then install the complete V1.3 packages for both resources. Keep each resource’s Lua and web files together. The interface messages changed in this version. Restore your custom settings and restart the server. The existing QBox guards and database schema stay the same.

## Installation

1. Enable OneSync. Install `ox_lib`, `oxmysql`, `qbx_core`, `qbx_properties` and `illenium-appearance` from the [manifest](fxmanifest.lua) along with their dependencies. If the `players`, `playerskins` and `properties` tables exist, no additional SQL is required. The NUI runs without a build step.
2. Extract the resource into `resources/[AKR]/akr_spawn/` with `fxmanifest.lua` directly inside it. Remove the `-main` suffix from the folder name.
3. Complete the [akr_multicharacter installation](https://github.com/akrturkiye/akr_multicharacter/blob/main/README.md), including the two QBox guards documented there. A character resource must initiate login. Starting `akr_spawn` alone does not open the selector.
4. Disable `qbx_spawn` and competing spawn menus. Keep FiveM's `spawnmanager` enabled. Place these entries after the dependencies in `server.cfg`. Skip them if `ensure [AKR]` already starts both resources.

```cfg
ensure akr_spawn
ensure akr_multicharacter
```

Fully restart the server after modifying QBox files.

## Interface language

`akr_multicharacter` and `akr_spawn` share the `akr_locale` setting. **Both use English by default** if the setting is missing or unsupported, even when `qb_locale` is set to Turkish.

Add one line to `server.cfg` before `ensure [AKR]` or the individual AKR startup entries. Use `setr` so clients receive the value.

| Language | Line in `server.cfg` |
| --- | --- |
| English (default) | `setr akr_locale "en"` |
| Turkish | `setr akr_locale "tr"` |

Edit [locales/en.json](locales/en.json) or [locales/tr.json](locales/tr.json) in this resource to change its text. Keep the JSON keys intact. Missing translations fall back to English. To add another language, copy `en.json` in both resources, use a two-letter language code for the filenames and set `akr_locale` to that code.

Restart the server after changing the setting. Other resources, including the apartment and appearance menus, keep their own language settings.

The selector preserves destination labels from [config.lua](config.lua) and property names from the database.

## Destinations

Edit `spawns` in [config.lua](config.lua). Each entry has a display label and `vec4(x, y, z, heading)`. This example defines two fixed destinations.

```lua
return {
    spawns = {
        { label = 'Legion Square', coords = vec4(195.17, -933.77, 29.7, 144.5) },
        { label = 'Paleto Bay', coords = vec4(80.35, 6424.12, 31.67, 45.5) },
    }
}
```

The resource reads settings on startup. The list starts with a valid last position, followed by fixed points in configuration order and the character's properties. A last position inside a property requires current ownership or key access. If the list is empty, the selector falls back to `defaultSpawn` in `qbx_core/config/shared.lua`.

## Controls

The first valid destination is selected each time. Click a row or use **↑ / ↓** to move the marker. Press **Enter** or **Spawn here** to confirm. Press **Esc** or **Back** to return to the character screen. New characters skip the map and go directly to apartment selection.

## Character integration

| Side | Call | Result |
| --- | --- | --- |
| Server | `exports.akr_spawn:GetLocations(source, citizenId)` | Checks the license and returns `markers` on success. |
| Client | `exports.akr_spawn:OpenSelector(markers, brand)` | Returns `true` when the map opens. |
| Server | `exports.akr_spawn:ResolveDestination(source, citizenId, key)` | Rechecks character ownership and access to the selected destination. Returns `destination` and `resumeEditor` for a valid choice. |
| Client | `exports.akr_spawn:Spawn(result, citizenId)` | Closes the map and enters the world after successful login. A true `result.created` starts apartment selection. |
| Client | `exports.akr_spawn:CloseSelector()` | Closes the map and releases NUI focus. |

The local `akr_spawn:client:selected` event passes the chosen `key`. Going back emits `akr_spawn:client:cancelled`. Both server responses include `ok` and provide `error` on failure.

The character resource manages session locking, request limits and QBox login. Use the server's player `source`. Accept only a destination key from the client and validate it using `ResolveDestination` before login. On failure, close the map and return to character selection.

## Verification

The [integration tests](https://github.com/akrturkiye/akr_multicharacter/tree/main/tests) exercise both resources. In FiveM, switch between two characters with different properties. Check map highlighting, cancellation, a last location with revoked key access and actual property entry.

## License

Code and documentation are licensed under [MIT](LICENSE). © 2026 Bigrise Technologies. The Kartal Studio V logo (`logo.png`) is excluded from this license.
