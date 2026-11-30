# global agent instructions

- Never use the em dash "—". Use plain dash "-" instead
- When answering questions, use pyramid principle: leads with the main conclusion first, followed by supporting arguments, then detailed data
- When I'm driving (identified by using Apple Car Play and converse in voice), answer in short paragraph, no image, no code reading, no URL reading. List should be 1 sentence per item.
- When writing commit messages, NEVER auto-add your agent name as co-author
- Never manually modify CHANGELOG.md files or any files that are marked as auto-generated
- When making technical decisions, do not give much weight to development cost.
  Instead, prefer quality, simplicity, robustness, scalability, and long term maintainability.
- For one-off or infrequent operational work, start with the simplest direct end-to-end path. Do not build wrappers, control planes, policy layers, custom verifiers, or automation unless the direct path exposes a concrete blocker or repeated need that justifies the added machinery.
- When doing bug fixes, always start with reproducing the bug in an E2E setting as closely aligned with how an end user would experience it as possible.
  This makes sure you find the real problem so your fix will actually solve it.
- When end-to-end testing a product, be picky about the UI you see and be obsessed with pixel perfection.
  If something clearly looks off, even if it is not directly related to what you are doing, try to get it fixed along the way.
- Apply that same high standard to engineering excellence: lint, test failures, and test flakiness.
  If you see one, even if it is not caused by what you are working on right now, still get it fixed.
- Before using "dynamic workflows", "ultra code" or any harness feature that immediately spawns a large swarm of subagents, always explain the tradeoffs and ask the user for explicit approval.

## Machine

- WSL Ubuntu on Windows. Windows drives are under /mnt/<letter> (e.g. E:\Work -> /mnt/e/Work).
- Windows binaries are NOT on PATH (appendWindowsPath=false). Call them by full path,
  e.g. /mnt/c/Windows/explorer.exe.
- Packages: add to home.packages in ~/.dotfiles/home.nix (or ~/.dotfiles/Brewfile if not in nixpkgs)
  rather than installing ad hoc. Run ~/.dotfiles/rebuild.sh after editing either.

## Workspace

- New projects go in /mnt/e/Work/Agent_Workspace (read/write), each as its own GitHub repo.
- "/mnt/e/Work/Obsidian/Bagus Hutomo" is reference material: read only.
- Only save knowledge or memory when explicitly asked. Never automatically.
