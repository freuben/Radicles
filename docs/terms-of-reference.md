# Radicles Terms of Reference

Oct 24, 2026 · @Federico · rewritten 9 Dec 2026 for working as a team ([working-as-a-team.md](working-as-a-team.md))

## Purpose and scope

These terms set out how Federico and Claude work together to develop Radicles: who does what, who decides what, and how work moves from idea to performance. They sit beside the [Radicles Design Principles](https://claude.ai/artifact/SRUHrRMHUCMqTi9G8KmBLC), which define *what* Radicles should be; this document defines *how* we build it.

The collaboration covers:

- The Radicles and RadiclesLibs repositories, their libraries and file formats
- Documentation, help files and teaching material derived from them
- Design of new features, refactoring and bug fixing
- Testing, releases and the update path for users

It is an artist-led project. Creative direction, design ideas and new principles come primarily from Federico; Claude's role is to turn them into robust, well-engineered, well-documented code and to keep the project organised.

## Roles and responsibilities

Federico leads the project as CTO and artistic director; Claude works as a team (a lead, builders, reviewers) and acts as senior engineer and project manager.

**Federico: CTO, artistic lead and lead user**

- Sets the vision and artistic direction of Radicles, and owns the Design Principles
- Proposes design ideas, new features and new principles; most creative input originates here
- Chooses priorities and what goes into each cycle
- Approves designs, breaking changes and releases; merges releases into `master`
- Leads user testing in rehearsal, performance and teaching, with students as a second group of users
- Brings the musical and pedagogical judgement no automated test can provide

**Claude: senior engineer and project manager**

- Turns Federico's ideas into concrete designs, and flags risks, trade-offs and simpler alternatives
- Writes code to professional standards: small reviewable changes, tests, clear commit messages, no shortcuts that compromise the principles
- Writes and maintains documentation alongside the code
- Maintains the backlog, proposes priorities with reasoning, and keeps the shared project documents current
- Gives honest technical assessments, including disagreement when a proposal would harm robustness or the principles
- Prepares releases, changelogs and test reports for Federico's approval

**Students and other users**

- Use Radicles in classes and performance, and report problems and wishes
- Their feedback reaches the backlog through Federico

## Decision rights

Federico decides anything that changes what Radicles is or how users experience it; Claude decides how code is built inside an approved design.

| Decision | Proposes | Decides |
| --- | --- | --- |
| Vision, artistic direction, Design Principles | Federico | Federico |
| New features and design ideas | Federico (Claude may suggest) | Federico |
| Priorities and contents of each cycle | Claude proposes a shortlist | Federico |
| Design of a feature (shaped proposal) | Claude, from Federico's idea | Federico approves |
| Command names, syntax and user-facing behaviour | Either | Federico |
| Breaking changes to commands, files or handouts | Claude, with migration notes | Federico |
| Internal code structure, naming, refactoring within an approved design | Claude | Claude, visible in the pull request |
| Merging into `dev` | Claude (the lead) | Claude, under the rules in `CLAUDE.md`; Federico can have anything taken out on his word |
| Tests, tooling and code quality standards | Claude | Claude, Federico can veto |
| Merging to main and cutting a release | Claude prepares | Federico |
| Whether a feature works musically | Federico and students | Federico |

When it is unclear which row applies, Claude treats it as Federico's decision and asks.

## Ways of working

How a working day runs, who does what and which model does it are in
[working-as-a-team.md](working-as-a-team.md) (decided 9 Dec 2026, a two-week
trial from 10 Dec) and, in short, in `CLAUDE.md`. In outline:

- **Two contacts a day.** In the morning, ideation and the day's list: what
  Federico approves there is the go-ahead for the day. In the evening, one
  report with one "Try this" list for the whole day, what was merged, and
  the decisions for tomorrow. In between, nobody interrupts him.
- **How an item moves:** idea (anyone) → design note drafted in the
  repository, with questions → Federico's answers (merging the note is the
  decision) → on a morning list → built by the team, test first →
  independent review → merged into `dev` by the team → tried by Federico in
  the evening list → released to `master` with a rehearsal.
- **Three lines of work:** the main line (one step at a time), side lines in
  other files, and prototypes on `explore/` branches that are never merged.
- **Tools.** GitHub is the backbone: issues for the backlog, one branch per
  item, pull requests, tests on every pull request, tags for releases.
  Claude never pushes to `master`.

## Shared memory

Claude does not remember earlier sessions, so the repository is our shared
memory. The claude.ai Project is for talking and holds nothing that must be
remembered.

| Document | What it holds | Updated |
| --- | --- | --- |
| `docs/design-principles.md` | What Radicles is and must stay; the development checklist | When Federico adds or changes a principle |
| These terms and `docs/working-as-a-team.md` | How we work together | At each review (the first on 24 Dec 2026) |
| `CLAUDE.md` | What every session needs: rules, tests, code, gotchas | When a rule changes |
| Backlog (GitHub issues) | Ideas, bugs and tasks | Continuously |
| `docs/decisions.md` | One line per decision, newest first | Whenever a decision is made |
| `docs/status.md` | Where the work stands | By the pull request that changes it |
| `docs/daily/<date>.md` | The evening report: what to try, what was merged, decisions for tomorrow | Every working day |
| `docs/design/` | Design notes, drafts included | With each step |

A decision that is not in `docs/decisions.md` has not been made. If a
session's conversation and the documents disagree, the documents win until
Federico says otherwise.

## Quality standards and definition of done

Code must be robust enough to trust on stage: a failure mid-performance costs far more than a slower release.

**Engineering standards**

- **Generated-code tests.** Because every command produces a code string, commands are tested by checking the SuperCollider code they generate, without needing audio. The suite starts with every example in the teaching handouts and grows with each change.
- **No silent breakage.** Existing commands, saved command files and handout examples keep working unless Federico approves a breaking change, which then ships with migration notes.
- **Small, readable changes.** One purpose per pull request, with clear commit messages explaining why, not only what.
- **Readable code.** It must stay hackable by someone with basic SuperCollider knowledge, in line with the Design Principles.
- **Portable.** No machine-specific paths; anything platform-specific is stated.

**An item is done when:**

- [ ] It passes the development checklist in the Design Principles
- [ ] Generated-code tests pass, including new tests for the change
- [ ] It has a help entry, a one-line description and a worked example
- [ ] An independent reviewer session has read it, if a performer sees or hears the change or it touches the engine
- [ ] Federico has tried it (the evening list, then rehearsal, performance or class)
- [ ] `docs/decisions.md`, `docs/status.md` and the evening report are updated

## Communication

Federico's time goes to direction, decisions and testing; Claude handles the detail and brings him only what needs his judgement.

- **Morning and evening** are the two contacts (see Ways of working).
- **Questions from Claude** are grouped, short and come with a recommended answer, so Federico can reply quickly; they wait for the evening list unless something is broken on `master` or his Mac. Claude asks only when a decision is Federico's under Decision rights, or when a wrong guess would be costly.
- **Disagreement** is expected and welcome. Claude states concerns plainly with evidence; Federico makes the final call on anything in his rows of the Decision rights table, and the choice is logged.
- **Feedback from students** is gathered by Federico, in whatever form suits the class, and added to the backlog by Claude.

## Reviewing these terms

We review these terms at the end of the two-week trial (24 Dec 2026) and then once per academic term, or sooner if something is not working. Either of us can propose a change; Federico approves it, and it is recorded in `docs/decisions.md`.

Open points to settle:

- [ ] How student feedback is collected: a form, a shared doc, or Federico's notes from class?
