# Feather 1.8.387 — temporary Feature tab suspension

ATLAS_FEATURE_MANAGEMENT is false. The native condition controller is not
constructed, so its periodic and event-driven calls cannot apply settings.
Feature switch callbacks still save account preferences but return before any
Atlas toggle dispatch. The background Coconut Crab feature gate and native
switch bridge are also blocked. Existing Atlas settings are not reset or restored.

The Feature tab explicitly states that ON/OFF only saves preferences while
management is disabled. Ordinary assist work, its required Stop Everything
lease, spender protections and separate Atlas startup behavior are unchanged.
This suspension concerns Feature tab management rather than disabling the assist.

The regression test executes the real extracted switch callback with both OFF
and ON and verifies two saves and zero Atlas writes. It also executes the actual
initialization guard and verifies the native condition controller is not created.
Focused suites passed 190 assertions/checks plus generated-core compilation.

Live Service4 reported AtlasConditions.Enabled false and “Temporarily disabled;
Atlas settings are untouched” on 1.8.387. The final fleet read confirmed all
eleven then-connected allowed clients on 1.8.387. Itzepicshark was excluded.
Source and loader were committed and pushed; loader 1.4.94 pins core f7dae23.
Pending receipts and user pause states were preserved during maintenance.
