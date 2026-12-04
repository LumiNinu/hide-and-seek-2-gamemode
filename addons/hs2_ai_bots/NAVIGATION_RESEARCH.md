# Navigation improvements inspired by LeadBot and D3bot

Source review (no third-party code copied):
- LeadBot: [navigator](https://github.com/LeadKiller/leadbot/blob/73bc1621824af728958492cfe4c58659cf646327/lua/entities/leadbot_navigator.lua), [Slashers](https://github.com/LeadKiller/leadbot/blob/73bc1621824af728958492cfe4c58659cf646327/lua/leadbot/gamemodes/slashers.lua). Persistent segment following is useful; direct Hammer OpenAwayFrom and live hidden target coordinates are inappropriate for HS2.
- D3bot: [path progress and position history](https://github.com/Dadido3/D3bot/blob/bf3399e07dada622f9009232c91432c68c91f800/lua/d3bot/sv_extend_player.lua), [walking](https://github.com/Dadido3/D3bot/blob/bf3399e07dada622f9009232c91432c68c91f800/lua/d3bot/sv_zs_bot_handler/basics.lua), [route search](https://github.com/Dadido3/D3bot/blob/bf3399e07dada622f9009232c91432c68c91f800/lua/d3bot/sv_path.lua).

HS2 adaptations:
- Ordinary intermediate points inside the configured circle may be credited on entering their actual NAV area only after a reachable, safe continuation is confirmed. Strict doors and mandatory landings remain strict.
- Recovery samples actual progress, permits more time on stairs and committed portals, and detects sustained back-and-forth motion around a stable goal. Try a checked local route repair before ordinary recovery. No added teleport or direct I/O.
- Preserve short committed portal/bypass movement across routine replans for the same goal. Do not retain it after a substantial goal change or opponent switch.
- Existing stamina, visibility, abilities and path budgets are unchanged. Extra checks are bounded to decision/arrival probes.

Verification: synthetic decision-predicate tests for oscillation, forward progress, idle and moving goals. Runtime GMod checks still required: slow descent, entering waypoint near edge with an embedded center, narrow doorway during chase, small oscillation near furniture, legitimate stationary attacks, and moving enemy.
