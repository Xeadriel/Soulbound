# Checkpoint saves

In the lobby the host can select New Game or load a slot. In local play either participant can choose the slot. The third pause page manages the files on this computer. Choose a new name or select a slot to overwrite. Deletion and overwrite require confirmation. Recovery Autosave is reserved for host loss.

Entering a checkpoint with either twin sets the next spawn location. Saving records progress without moving anyone. Loading builds a fresh World, places both twins with full health and restores shared inventory, discovered rooms, opened chests, permanent unlocks, completed puzzles and defeated bosses. Regular enemies return and unfinished encounters restart. Rejoining uses live state instead.

Slot files live in `user://saves/`. Keep a backup before moving authored nodes. Add old and new world-relative keys to `CheckpointState.RENAMED_KEYS` when reorganizing released content. Network IDs are never disk keys.
