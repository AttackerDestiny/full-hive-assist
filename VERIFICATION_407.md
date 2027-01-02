# Feather 1.8.407 — resume farming on funding waits

Core `b9fcb0ce3586e8478d49b1b3aca7e1f6be16d257`; loader 1.4.113 `68b45805b8875baeb65a98b0f73ee7bdc3d5a4d2`.

Yzzz entered this session with native Stop Everything already checked. Ordinary release restored that checked state and relinquished ownership, leaving funding waits unable to earn honey. Funding waits now perform one verified native resume after normal cleanup, even without a remaining lease. No repeated toggle on a poll timer: an acquired assist job resets the handoff marker; subsequent manual pauses during the same funding wait remain untouched. Non-funding waits retain original-state restoration. Explicit Feather pause/stop, dry run, cleanup errors and unresolved item/Star work block the resume. Tasks and receipts are retained.

Focused test run: 1,026 assertions plus core compilation passed, including eight new handoff tests. No full-suite claim.

Live Yzzz: version 1.8.407, activity Saving honey for Petal Belt, Report.AtlasPaused=false, FullHiveAtlasOwned=false, no active roll task or rolling lease, no uncertainty. Focused native checkbox probe confirmed its actual TextButton text changed from checked glyph to empty; duplicate probe rows are the same path exposed through CoreGui/gethui roots, not proof of duplicate UIs. Later stats reads may be pending normally. The native pause release is verified; a full farming cycle is not claimed observed.

Latest loader dispatched to seven connected allowed accounts; Yzzz execution/version confirmed. Other scheduled executions are not treated as completion proof. Itzepicshark excluded; Atlas remains separately loaded.
