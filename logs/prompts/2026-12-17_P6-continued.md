P6 continued (PI: David Moore, 17 Dec 2026). The P6 session stopped after its start entry
(76a93d7). Resume P6 exactly as in logs/prompts/2026-12-17_P6-lsm-forms.md, with one change:

- Do not download the ReESH files or make any network request. Treat US-SRM like US-SRG:
  anchor set A3 only, no matric-potential forms there. Log this in the SESSION_LOG and
  logs/unknown_log.csv ("ReESH US-SRM curve not used; download skipped after the first
  session stopped; PI to supply the files").

UNATTENDED RUN. Do not ask questions mid-run. Start with git pull. Write a SESSION_LOG entry
recording that the first P6 session stopped after its start entry and that this session
resumes it. Commit the code before running it, and commit and push after each script
completes, so progress is visible on GitHub. If a step will run longer than 20 minutes,
log that before starting it.

Write SESSION_LOG entries at the start, if anything goes wrong, and at the end,
committing and pushing each. Save this prompt as logs/prompts/2026-12-17_P6-continued.md.
Log, commit and push per CLAUDE.md.
