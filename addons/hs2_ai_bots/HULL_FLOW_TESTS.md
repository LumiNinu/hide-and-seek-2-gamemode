# Tight hull and continuous waypoint handoff

- Costume movement uses the configured HS2 standing/duck hull; standing checks also account for current physical bounds. No reduced physical hull, forced velocity, collision overrides or new teleport.
- Removed the artificially shrunken standing lookahead. Check normal stance, actual duck stance, and supported steps instead.
- Recovery can choose short 24/36-unit movement in confined spaces after ordinary probes fail; it uses actual hull and supported floor, and allows crouch transition time. Recovery attempts can finish after a genuine short displacement.
- Prepare a safe continuation before the patrol circle, even on an A* path. On a confirmed arrival, transfer locomotion immediately to the next reachable segment and reset obsolete stop/crouch state. A blocked or unsupported segment still stops and requests a decision.
- Runtime verification: tall 32x32x88 pill in low doorway, narrow side-step, standard vs crouched hull, circles with embedded centers, walking/sprinting transitions and corners. No GMod engine test was run.
