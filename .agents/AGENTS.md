# Project Rules for Three Black Crows Strategy Workspace

## Session Persistence & Memory Rule (MANDATORY)
1. **Always Read Prior State at Session Start:** At the beginning of every turn or session, read `Current_Session_State.md`, `Strategy_Master_Document.md`, and `Full_Chat_Transcript.md` to maintain full continuity.
2. **Update Master Documents & Transcripts:** At the end of every active conversation session, automatically update:
   - `Current_Session_State.md`: Summary of discoveries, active rules, and latest session achievements.
   - `Full_Chat_Transcript.md`: Complete chronological log of user prompts and assistant responses.
   - `Strategy_Master_Document.md`: Update any core specifications, win rates, presets, or risk settings.
