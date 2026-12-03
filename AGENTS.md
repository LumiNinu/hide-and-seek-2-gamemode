# HS2 development instructions

Respond to the owner in Russian. This repository is a code-only snapshot of the supplied Halloween Update and HS2 AI Bots V21, not a complete playable installation.

- Inspect current source before changing behavior. Do not reapply historical patches or assume old versions match V21.
- Keep AI in `addons/hs2_ai_bots`, modular, with a private namespace. Prefer small targeted changes. Do not modify the gamemode for bot-only fixes unless necessary and explicitly agreed.
- Respect GMod GLua, server/client realms, hook ordering, network contracts and Lua 5.1 semantics. Check actual native HS2 handlers, cooldowns, hulls, stamina, roles and round state; do not bypass gameplay restrictions.
- Preserve player behavior, SQLite data, purchases, HUD, camera, emotes and existing fixes. Do not reset databases or add credentials to the repository.
- AI must not know hidden opponent positions except during legitimate reveal effects. Hearing is approximate; chase music conveys danger, not coordinates. Respect Ao Oni disguise.
- Keep NAV heat out of active pursuit/escape. Prefer reachable routes, avoid dead ends, support doors/buttons, crouching, jumping and safe drops. Use actual custom hulls. Unstuck: walk first, then short collision-checked relocation only if needed; never cross closed doors.
- Preserve performance budgets, stagger decisions, cache expensive queries, avoid per-tick full map searches. Keep visual debugging optional and admin-only.
- Before delivery review diff, check syntax where supported, test isolated logic and state what was not tested in GMod. Do not claim runtime success from static checks. Update documentation for changed commands/modules.
