# Saint Morrow · Multiplayer chess

Roblox Luau · [Watch the game demo](https://www.youtube.com/watch?v=vF9i2-_gLQs) · [View my portfolio](https://aurumzdev.carrd.co)

The demo shows only the first few moves of a chess match. Click any script name below to read its full source. For rules that come up later in a game, including pawn promotion and checkmate, start with [TableRules](ReplicatedStorage/TableRules.luau).

## How a move works

1. [QuarterBoard](StarterPlayer/StarterPlayerScripts/QuarterBoard.client.luau) handles selection, highlights possible moves and sends the player's choice to the server.
2. [QuarterTables](ServerScriptService/QuarterTables.server.luau) checks the match, distance to the table and turn order.
3. [TableRules](ReplicatedStorage/TableRules.luau) tests the proposed move on a copy of the board. If the move leaves the player's king in check, the rules reject it.

The rules also cover castling, en passant, promotion and draw detection.

## Project scope

The three linked scripts include the full implementation for context.

The scripts also support other table games. They depend on objects in the original Roblox place, so this repository is a source sample. All three files compile, but strict type-checking issues remain.
