# Feather 1.8.320: official Atlas setting management

The supplied atlas_v1.0.lua confirms native AddSlider owns a drag updater that synchronizes its config cell, displayed value, indicator and saveConfig callback. In the live official release its captures are held in a VM array instead of separate closure upvalues. Feather now binds that exact updater only after matching the owned slider frame, indicator, value label, config key and numeric bounds. No direct config assignment or substitute save callback is introduced.

Atlas also detaches inactive tab canvases. The native uiParts registry is now resolved once from its Home/Combat/Config/slider keys, anchored to the current Atlas window. Detached controls can be found while Home remains selected. A replaced native window invalidates the cache. No automatic tab activation is used.

Offline: compilation and 11,687 checks passed, including exact captured-slider identity and detached tab registry ownership/invalidation.

Live Yzzz450: isolated native callback roundtrip changed Vicious/Windy/Mondo to 11/11/14, then restored 12/12/15 with matching native config and UI text. A second test lowered them again and left correction to the ordinary production condition manager. Its natural report at 1798268669 confirmed all three corrected to 12/12/15 with Changed=true and no errors. All other reported native condition controls also matched desired values.

A 26-sample observation passed: Home remained selected, condition timestamps advanced from 1798268646 to 1798268669, and the final three sliders matched 12/12/15. Production remains on official Atlas with visible Feather WindUI.

Independent MCP version/UI reads confirmed 1.8.320 running on all four clients in the final inventory: Yzzz450, QuackAltear5, QuackTest03 and QuackAltear1. The three Service clients present during dispatch disconnected before verification; their successful upgrade is not claimed. No persistent reconnect watcher was installed.
