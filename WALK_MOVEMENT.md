# Feather movement

Controls → Movement mode offers **Tween** and **Walk**. The choice is saved per account. Walk is the default when no movement preference is saved. Existing saved Tween or Walk choices remain authoritative. The Tween speed slider applies only to Tween; Walk uses the character's current walking speed and Atlas's enabled jump shortcuts. Feather Walk uses ground routes; Atlas's own cannon preference is unchanged.

Walk reads the running Atlas waypoint data and uses the repaired search with native jump/landing handlers. Feather runs the walking loop itself, with cancellation, a six-second no-progress timeout, bounded waypoint/route durations and final interaction proximity checks. It does not call Atlas's character-reset fallback when no path exists, or silently fall back to Tween.

The shared movement entry point covers shops, dispensers, Blender, hive pads, amulet stations, planter approaches and treasure approaches. Existing action-specific access checks remain. Walk additionally checks route segments against native gate requirements before travel and again during travel. A blocked gate or unavailable route waits without sending the shop/item action. A walking route cannot collect an airborne token that cannot be reached on foot.

The exact Atlas graph binding is discovered once and reused while its Atlas window remains available. Missing or ambiguous bindings stop the movement. Gummy lair entry stays in Feather's existing Gumdrop entry workflow; the walker does not consume a Gumdrop through an unreceipted Atlas shortcut.

`FullHiveTravelCheck` is a one-shot developer diagnostic serviced by the serialized Feather loop. It accepts an account/job-bound list of destination parts, performs movement/proximity checks with Walk, records each outcome and action-count baseline, then restores the previous movement mode and Atlas lease. It does not buy, craft, feed, roll or generate amulets. Cannon travel may use native free transport. Pending/uncertain item work, Star execution and human pause block the diagnostic.

The search repairs missing declared bidirectional links in a private copy, includes the initial approach node, filters disabled shortcut edges, and rejects closed gate crossings using actual requirements. Up to three route attempts can exclude the exact blocked edge. Shop Terrain volumes use their floor, not their top. MoveTo is refreshed twice per second rather than every frame.

The bundled Atlas artifact also receives route/shortcut filtering, bounded blocked-walk errors, no forced character death on missing paths, and separate travelling/activating messages. Existing Atlas sessions retain their already loaded source. No automatic rejoin or duplicate Atlas startup is performed to install it.
