# Feather 1.8.382 — Star Jelly mode precedence

Service5 stopped with “Auto Jelly must be cleared before Star Jelly spending”.
Its retained report showed collector-fallback, RecoveryAutoJelly true and
RollMode recovery. The caller requested OFF for Star Jelly, but mode() replaced
that request with recovery settings before the final spending guard.

The item is now passed to mode(). Star Jelly ends the current Auto Jelly stage,
rereads native state and requires disabled Auto Jelly, no gifted requirement,
no Mythic rarity mode and an empty selected set. This branch returns before
recovery, Legendary or SSA setup can override it. The existing final spending
guard, fresh hive/item checks and no-replay receipts remain unchanged.

Six focused regression assertions execute the actual extracted runtime mode
function against recovery, Legendary and SSA plans. Each must clear once, remain
OFF and fail closed if the reread still reports enabled. Other focused suites
and generated core compilation passed, totaling 182 assertions/checks. No full
suite pass is claimed.

Live Service5 loaded 1.8.382 and resumed running with no retained error. It moved
through Blender/progression work. Its remaining Star Jelly was still one at the
last check; a successful natural Star Jelly roll has not yet been observed.
Do not claim an item outcome from the mode regression tests.

Service1 and Service3 had actual outstanding RetrievePlayerStats requests.
Those requests were neither cleared nor resent. Service3 temporarily remained
on 1.8.381 while waiting for its existing read. The final fleet read confirmed
all nine then-connected allowed clients on 1.8.382. Disconnected sessions are
not claimed updated. Itzepicshark was excluded.

Source a76de4b and loader 1.4.89 were committed and pushed. Atlas was not loaded
or restarted, and unresolved item/crafting requests were preserved.
