# Brief: <the piece of work, in a few words>

A brief is the only context a session gets. The lead writes one for every
piece of work and gives it to the session that does it. Replace each
`<...>`; drop a line that does not apply.

- **Line:** <main line | side line | prototype | groundwork | fix>
- **Model:** <Opus | Fable | a smaller model>, because <one line>
- **Go-ahead:** <the morning list of <date>, item <n> | the decided note `docs/design/<file>.md` | a fix Federico asked for>
- **Copy of the code:** worktree `<path>`, branch `<prefix>/<name>` from `dev`
  (never the main checkout, which is Federico's)

## Goal

<What should be true when this is done, for the performer if they notice
anything: one short paragraph.>

## Read first

- `CLAUDE.md`, and <the note, issue or files this rests on>

## Files

- **May change:** <files or folders>
- **Must not change:** <files another session is writing; anything outside the worktree>

## Done when

- <behaviour, in plain words>
- <tests: which new ones, written first and checked to fail without the change>
- <snapshots: none change | these change, and why>

## Rules for this session

- Decisions that are Federico's (behaviour a performer notices, names,
  syntax, anything hard to undo) are not taken here: write the question,
  with a recommended answer, in the report, and carry on with the rest.
- Stage files by exact name; never `git add -A`, `git add .` or a folder.
  The repository is public.
- <Tests: start a cloud run with `gh workflow run tests.yml -R freuben/Radicles --ref <branch> [-f case=<case>]` and check it every few minutes | the lead runs the tests>
- <Commit and push: yes, ending with the model's Co-Authored-By line | no, the lead does>

## Report back

1. What changed, in a few lines, and the files.
2. Tests: which were added, that they failed without the change, the
   cloud run's result (its link).
3. Snapshots that changed, and why.
4. Questions for Federico, each with a recommended answer.
5. Anything not done, and why.
