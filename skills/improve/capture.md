# Capturing plugin friction

Shared reference for the end-of-run friction check every skill carries. Read it only when a skill's closing line sends you here. It takes seconds; silence is the normal outcome.

## What counts as a plugin gap
- Ambiguous or contradictory wording in a skill, agent or template that forced you to guess.
- A config key, template or contract page that disagrees with the skill that uses it.
- A step you had to improvise because the instructions did not cover the situation.
- A `MISSING_SCOPE` or similar stop caused by what the plugin asked for or failed to ask for, not by the request itself.
- A tool or command failure caused by how the instructions worded the call.

## What does not
- Bugs, failing tests, or design problems in the repo you are working on.
- One-off environment issues (network, auth, missing local tools) unrelated to the wording.
- Preferences about style with no concrete failure behind them.

## How to record it
Append one line per gap to the `Suggested plugin improvements:` list at the end of your report (create the list if absent; if you produce no report, say it in your final message). Do not file issues yourself; the `improve` skill does that.

Each line is generic and anonymised:
- Name the affected skill, agent or template and the wording or step at fault, then the suggested fix.
- Never include names, owners, paths, URLs, issue IDs or secrets from the repo you are working in.

If nothing qualifies, add nothing.
