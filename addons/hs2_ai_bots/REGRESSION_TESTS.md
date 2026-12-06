# AI regression patch: waypoint radius, door use, stairs, Bendy

- Ordinary arrival uses the configured circle, including the full-height fallback, not the personal hull's 36-unit cap. A blocked endpoint may count only after identifying its own prop or a near-endpoint wall on the same NAV surface. Intermediate contact still requires a checked continuation. Strict portal and mandatory jump landing checks remain separate.
- Walkable stair descents use short supported hull sweeps and centre-floor sampling. NAV stairs are not treated as narrow door portals. Slow walking remains intentional; no teleport or forced velocity is added.
- Open or moving doors are never toggled by the door input state machine, including linked buttons. Open brush doors go into crossing instead of another use attempt.
- Bendy cutout placement checks the native spawn position, clearance, floor, NAV width and two supported bypasses. This is intentionally conservative and may reduce placement frequency; native cooldown and model spawn are unchanged.
- Design references: LeadBot (path segment progression), Facepunch NAV_MESH_STAIRS, Custom Gmod Bot navmesh guidance. No third-party source copied.
- Runtime verification needed in GMod: enter an ordinary circle at its edge with a prop in its centre; confirm strict points and different floors do not get credited; walk up/down stairs in both directions; open/closed/moving brush and prop doors and linked buttons; Bendy cutout in wide versus cramped rooms. Compare profiler with several bots. No change to gamemode, HUD, stamina, or player abilities.
