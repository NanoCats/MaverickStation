# Ammo band handoff

The first commit is the original prototype. It generates a fallback stripe at runtime and gives uncolored holdable magazines a light gray band. The prototype predates the design feedback.

The PNGs are review mockups. The corrected sheet shows the latest placement proposals in magenta. The close-up shows the .300 and Murphy studies.

## Implementation scope from review

- Support pen markings for holdable magazines that crew can realistically acquire during a round, including ruins, events, and the black market, when the magazine can load more than one kind of ammunition.
- Use the WT-550 band interaction as the reference. Marks identify ammunition type. Preserve existing default artwork and preset colors.
- Prefer sprite-specific marks. Recolor the Bulldog drum center, retain existing Trappiste and .50 BMG indicators, and use the Kiboko box and Lanca side panels.
- Keep power packs and other single-ammo magazines outside the pen-marking scope. The .300 and Murphy placements are visual studies.
- Review the art before implementation. Test the branch before opening a pull request.

The original prototype compiled under BYOND with zero errors and three direct-compiler warnings. The sprite mockups have only been reviewed as PNGs.
