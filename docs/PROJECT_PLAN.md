# J.A.R.V.I.S. Project Plan

Independent Android personal AI assistant.

## Locked decisions
- Android first
- Wake phrase: Jarvis
- Cinematic British male voice direction
- Bangla, English, Hindi conversation
- Voice-first, hands-free target

## Milestones
1. Flutter Android foundation and CI build
2. Voice input/output conversation loop
3. Wake-word detection using a foreground microphone service
4. AI reasoning and tool orchestration
5. Persistent memory
6. Permission-based Android device actions
7. Optional PC and web integrations

## Safety and reliability
- Keep this repository and its credentials separate from FLIXORA.
- Never expose API keys in source control; use GitHub Actions secrets or a secure backend.
- Ask for confirmation before sending messages, deleting data, making purchases, or sharing private information.
- Explain microphone use and provide a clear stop-listening control.
- Test each milestone before expanding scope.
