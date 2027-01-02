# Feather 1.8.406 — reserve amulet honey from Royal Jelly

Core commit `9f5bc1657fcd2f121793cf3784fd2f70d7dbe15c`; loader 1.4.112 commit `f16e8139eea3681f73eb856945d2310470a1decf`.

Royal Jelly admission, recovery affordability and final post-travel purchase validation previously used hive/gear/egg reservations but omitted the current Star Amulet target price. Added a fresh-data jelly-specific reservation using the existing amulet policy. It protects the target price in addition to other reservations and clears when the equipped amulet satisfies policy or AutoAmulets is disabled. Generator affordability remains independent, avoiding a doubled SSA charge. Owned jelly may still be consumed under existing batch/task rules; no receipt or inventory was cleared.

Focused checks: 1,018 assertions plus core compilation passed. Twelve funding checks cover SSA reserve, other reservations, exact/partial/full funding boundaries, acceptable/unsuitable equipped SSA, disabled policy and final dispatch gates. No full-suite claim.

Live QuackAltear1: version 1.8.406 running, native settings window closed, no uncertain request. Reports JellyAmuletReserve=10,000,000,000 and Saving for Supreme Star Amulet Generator. Owned jelly remained 10,000 across samples while honey increased 524,759,100 -> 526,904,841 -> 528,098,454. It was travelling to its hive to use owned jelly. No new jelly purchase or actual SSA generation occurred during these observations; natural purchase blocking at a later exhausted batch is not claimed observed.

Latest loader dispatched to seven allowed connected clients at deployment snapshot, including QuackAltear1. Actual version confirmed there; other scheduled executions are not claimed verified. Itzepicshark excluded. Atlas remained separately loaded.
