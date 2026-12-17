P3 continued (PI decision, 16 Dec 2026): accept the Fsoil out/derived files as the
frozen outputs of tag analysis-freeze-2026-12-16, on the evidence in
out/P3_bridge/fsoil_provenance_check.csv (70 of 70 reproduced byte-identical at
847ead4; Reco-chain code unchanged from 96834a4 to the tag). This includes the on-disk
years_sum1_DM.csv, identified by the sha256 recorded there; verify that sha256 before
reading it and STOP if it differs. Mark the unknown-log entry from R/08 as ANSWERED.

UNATTENDED RUN. Do not ask questions mid-run. Where a choice is not settled, take the
most conservative option, record it in the SESSION_LOG and the report, and continue.
Follow CLAUDE.md.

Run P3 steps 1 to 5 exactly as written in logs/prompts/2026-12-16_P3-bridge.md
(vendored code, bridge step 1 test, daily driver checks, bridge steps 2a, 2b and 3,
report), skipping step 0 (done) and replacing its provenance gate with this decision.
Update out/P3_bridge/README.md in place.

STOP after P3 for PI review. Do not start P4.

Write SESSION_LOG entries at the start, if anything goes wrong, and at the end,
committing and pushing each. Save this prompt as
logs/prompts/2026-12-16_P3-continued.md. Log, commit and push per CLAUDE.md.
