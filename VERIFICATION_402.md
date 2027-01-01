# Feather 1.8.402 — repeated owned-equipment journeys

The screenshot account was explicitly not connected, so its exact live failure
could not be observed. Native inspection and a Guild route test used Yzzz.

A real stale-state loop was identified in the equipment flow. Full server stats
updated owned collections but omitted EquippedAccessories, EquippedCollector and
EquippedSprinkler from ClientStatCache synchronization. An equip journey that
found the item already equipped after arrival returned without recording that
verified completion. A later cached read could choose the same journey again.
The native Sprinkler PlayerHasEquipped function was inspected and directly
compares the item type to the snapshot's EquippedSprinkler field.

Refresh now copies those authoritative equipped fields. An apparent upgrade is
also checked against fresh server facts before travelling. If already equipped,
the actual verified completion is recorded with zero movement/item actions.
The same check after arrival handles equipment changed during travel and avoids
another Equip request. Genuine unequipped upgrades still travel, revalidate the
shop/ownership, dispatch once and confirm server equipment before clearing the
receipt. The UI says Checking/Confirming equipment during those reads rather
than retaining Walking after arrival. No fabricated state or retry timer added.

Focused suites:998 checks plus core compilation passed. New cases exercise
authoritative equipped-field synchronization, stale-cache preflight, equipment
completed during travel, zero duplicate item actions and no repeated journeys.
No full-suite pass claimed.

The unchanged Guild route completed on Yzzz: Guild floor and own hive both
grounded/released at distances2.9980 and2.9965. Actions43→43, no item action.
After deployment, Yzzz ran1.8.402 with18 successful stats reads and the expected
Diamond Drenchers/Porcelain Dipper/accessory loadout in cache; it was waiting
normally with AtlasOwned false and no equip action/error. Other connected
clients were dispatched; reads confirmed402 on Altear5, Lady3 and RbxGrayson.
One client read timed out. The screenshot account still needs the latest loader
and remains unverified. No claims are made about all Guild approaches or its
unobserved movement capabilities. Itzepicshark excluded.

Core8606d0b; loader1.4.109 atcfeea6e.
