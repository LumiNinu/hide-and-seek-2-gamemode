# Waypoint registration audit

The visual "capsule" is a cylinder used for registration, not a physical collision hull. The ordinary radius is the configured waypoint radius (default 72), and the height is computed from the current stance. Strict door points and required landings retain their separate checks.

Changes: per-point bounded probe cache (pending is not rejection); endpoint prop verification at two additional heights; verified short continuation for longer next segments; consume verified contacts before relocating embedded points; check local bypass first; draw the same ordinary radius as the actual registration predicate. Physical movement collision and gameplay are unchanged.

Runtime tests needed: near-edge contact at a desk, elevated prop, long next segment, thin wall/closed door, different floors, strict door points and landing. Verify FPS and command continuity with several bots. Static review is not an engine test.
