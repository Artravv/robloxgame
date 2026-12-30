# Vacuum Animals!

A small Roblox Studio prototype built with placeholder Parts only.

## Install in Studio

1. Open a Baseplate experience.
2. In **View**, enable **Command Bar** and **Explorer**.
3. Create a Script in **ServerScriptService** named `VacuumAnimalsServer`; paste `src/ServerScriptService/VacuumAnimalsServer.server.lua`.
4. Create a LocalScript in **StarterPlayer > StarterPlayerScripts** named `VacuumAnimalsClient`; paste `src/StarterPlayer/StarterPlayerScripts/VacuumAnimalsClient.client.lua`.
5. Press **Play**. The server creates the map, remotes, animals, private pens, and UI-facing game state at runtime.

The server creates all gameplay assets and remotes, so no external assets or manual map construction are needed.

## Play

- PC: aim at a wild animal and hold the left mouse button for the catch duration.
- Touch: aim at an animal and hold **CATCH**.
- Press **UPGRADE** to buy the next vacuum level.
- Captured animals are placed in your private pen and produce coins every 10 seconds.

## DataStore

The game uses DataStoreService with a safe in-memory fallback when API access is disabled or unavailable. For Studio persistence, publish the experience, then open **Game Settings > Security** and enable **Enable Studio Access to API Services**. Use a separate test experience for Studio DataStore testing.

## Multiplayer

Capture reservations are server-owned and exclusive per animal. To test two players, use Studio's **Test > Start** with 2 players. A second player attempting the same animal is rejected while the first capture is active.

## Structure

- `src/ServerScriptService/VacuumAnimalsServer.server.lua`: map, persistence, economy, spawning, catch validation, pen ownership.
- `src/StarterPlayer/StarterPlayerScripts/VacuumAnimalsClient.client.lua`: targeting, hold input, beam, progress and upgrade UI.
