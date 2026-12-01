<p align="center"><img src="assets/banner.svg" alt="Conventional Commits: Release Notes From Chaos" width="100%"></p>

| | |
|-|-|
| **Time** | 90 min |
| **Cost** | free |
| **You need** | Git and bash in your Ubuntu environment |

## How this lab works

1. **Fork** this repository to your own GitHub account (button at the top right).
2. Clone **your fork** in your Ubuntu environment (WSL on Windows, your OrbStack machine on Mac).
3. Read the lab below (the same text is in [`LAB.md`](LAB.md)) and follow the mission.
4. Commit the files the lab asks for. There is no questionnaire: your files and your fork are the submission.
5. Commit and push. Open the **Actions** tab of your fork (click *I understand my workflows, go ahead and enable them* the first time). The **Lab check** shows what is still missing.
6. When the check is green, **submit the URL of your fork** in the course platform.

> [!NOTE]
> The check only looks at the files the lab asks you to commit. Your instructor reads your work and may ask you to explain any line.

<p align="center"><img src="assets/divider.svg" alt="" width="100%"></p>

## 🎬 The situation

<p align="center"><img src="assets/gifs/situation.gif?v=65aae16a" width="300" alt="Commit messages becoming a changelog and a version number"></p>

```text
## Release notes - Clippy, next release

(this is the page the product owner opens on Monday)

 - wip
 - fix stuff
 - update
 - update
 - asdf
 - ... 195 more lines like these
```

*"What exactly changed since the last release? A patch, a minor or a major? Customers are asking."* Nobody can answer, and someone reads 200 commits by hand to write these notes, every release. Start at the end: the notes above are what you have, and what you want is a page that **writes itself**. To get there the history needs a **rule**, the release notes must be **generated from it**, and the version number must be **computed, not argued about**.

> [!IMPORTANT]
> **Your mission**
> - Learn the Conventional Commits format by reading real history
> - Block bad commit messages automatically with a **commit-msg hook**
> - Write `changelog.sh` that builds release notes from commits since the last tag
> - Write `next-version.sh` that decides the next semantic version
> - Clean up a messy branch without losing a single commit

**Time:** 90 min | **Cost:** free | **You need:** Git and bash in your Ubuntu environment

> [!NOTE]
> **New to scripts?** You will not write three programs from scratch. The repository already contains `hooks/commit-msg`, `changelog.sh` and `next-version.sh` with all the plumbing done and a worked example in each. Your job is the **rules**: the few lines marked `TODO`. Every part below explains exactly what those lines must do.

<p align="center"><img src="assets/divider.svg" alt="" width="100%"></p>

## Before you start: commit messages with a grammar

A **Conventional Commit** message starts like this:

```text
type(scope)!: subject
```

| Part | Required? | Example | Meaning |
|------|-----------|---------|---------|
| `type` | yes | `feat`, `fix`, `docs`, `chore` ... | what kind of change |
| `(scope)` | no | `(api)`, `(stats)` | which part of the app |
| `!` | no | `feat(stats)!:` | this change **breaks** existing users |
| `: ` | yes | colon and **one** space | the separator |
| `subject` | yes | `add custom aliases` | what changed, in a few words |

Why bother? Because a computer can then read the history: write the release notes, and decide the next **version number**. Versions have three numbers, `MAJOR.MINOR.PATCH`:

| The commits since the last release contain | The next version from `1.2.0` is |
|--------------------------------------------|----------------------------------|
| a breaking change (`!` or a `BREAKING CHANGE:` line) | `2.0.0` (major) |
| a `feat`, nothing breaking | `1.3.0` (minor) |
| only `fix` commits | `1.2.1` (patch) |
| only `docs`, `chore` and the like | `1.2.0` (no release needed) |

**Running a script.** A script is a text file of commands. You run it by typing its path: `./changelog.sh` means "the file `changelog.sh` in this folder". If you get `Permission denied`, make it executable once: `chmod +x changelog.sh`.

<p align="center"><img src="assets/divider.svg" alt="" width="100%"></p>

## Part 0 - Set the scene

Fork this repository, clone your fork, go into its folder and run the setup:

```bash
cd devops-lab-conventional-commits
./setup.sh
```

It creates a Clippy repository with a realistic history in `sandbox/clippy` (ignored by Git: it is your playground). It ends by listing the unreleased commits:

```text
Done. Repository: /home/you/devops-lab-conventional-commits/sandbox/clippy
Tag v1.2.0 is the last release; commits after it are unreleased.
a1bb1b7 fix stuff
f2570c5 feat(stats)!: rename fields in /stats response
8d43473 chore(deps): bump fastapi
5dd179c wip
ae62f4d docs: update README
9f9e910 fix(redirect): return 404 for unknown code
dd73ab1 fix: handle empty url
1483074 feat(api): add custom aliases
```

Your hashes (the codes on the left) will differ.

<p align="center"><img src="assets/divider.svg" alt="" width="100%"></p>

## Part 1 - Recon: read the history

<p align="center"><img src="assets/gifs/recon.gif?v=5fa97b3c" width="640" alt="Terminal recording: a commit history full of messages like wip and fix stuff, and a count of messages that break the rule"></p>

Go into the sandbox and look (newest commit first):

```bash
cd sandbox/clippy
git log --oneline v1.2.0..HEAD
git tag -n
cd ../..
```

`v1.2.0..HEAD` means "the commits after the tag `v1.2.0`". The last line takes you back to the lab folder (`..` is "the folder above").

1. Which commits follow the pattern `type(scope): subject`? Which do not?
2. Write down, for **each** unreleased commit, what kind of change you think it is (new feature, bug fix, docs, chore...) and whether a customer would notice it.
3. Which one would break existing users of the API? How could you tell from its message?
4. Read the Conventional Commits rules in the lesson or at `conventionalcommits.org`. In one sentence each: what do `feat`, `fix`, `!` and a `BREAKING CHANGE:` footer mean for the version number?

> [!NOTE]
> **Predict** If you released today, which version would it be: 1.2.1, 1.3.0 or 2.0.0? Write your prediction. You will check it with your own script later.

<p align="center"><img src="assets/divider.svg" alt="" width="100%"></p>

## Part 2 - Build the gatekeeper: a commit-msg hook

A **hook** is a script Git runs by itself at a certain moment. Git runs `commit-msg` just before saving a commit, and gives it the path of a file that holds the message. If the script exits with an error, the commit is refused. That is how a team stops `fixed stuff` from ever entering the history.

Open `hooks/commit-msg` in your editor. It reads the first line of the message and compares it with a **regular expression** (a "regex": a pattern that describes text). The pattern is built from pieces; two pieces are `TODO`.

**Regex cheat sheet** (only what you need here):

| Write | Matches |
|-------|---------|
| `abc` | exactly `abc` |
| `[a-z0-9-]` | **one** character: a lowercase letter, a digit or a dash |
| `+` after something | that something, **one or more** times: `[a-z]+` matches `api` |
| `.` | any one character |
| `{3,72}` after something | that something, 3 to 72 times: `.{3,72}` is "3 to 72 characters of anything" |
| `?` after a group | the group is optional |
| `\(` and `\)` | a real bracket character (a plain `(` means "start of a group") |
| `^` and `$` | the start and the end of the line |

**TODO 1, the scope:** a real opening bracket, one or more lowercase letters, digits or dashes, a real closing bracket. **TODO 2, the subject:** 3 to 72 characters of anything. The rest of the hook (the types, the optional `!`, `: `, the error message) is done.

<details>
<summary>Show a hint for TODO 1</summary>

Put three cheat-sheet rows next to each other: `\(` then `[a-z0-9-]+` then `\)`.

</details>

**Test it by hand** before you switch it on, with a message that must fail and one that must pass:

```bash
echo "fixed stuff" > /tmp/m && hooks/commit-msg /tmp/m; echo "exit code: $?"
echo "fix(api): handle empty url" > /tmp/m && hooks/commit-msg /tmp/m; echo "exit code: $?"
```

The first one should print:

```text
Commit message rejected.
  expected: type(scope): subject   for example: fix(api): handle empty url
  types:    feat fix docs style refactor perf test build ci chore revert
  got:      fixed stuff
exit code: 1
```

and the second only `exit code: 0` (0 means "success" for every program). Try a few more: `Feat: capital`, `feat:no space`, `fix(): empty scope`. All three must be rejected.

**Switch it on** in the sandbox repository only (`$PWD` is the folder you are in, so Git gets the full path of your `hooks` folder):

```bash
git -C sandbox/clippy config core.hooksPath "$PWD/hooks"
```

> [!WARNING]
> **Break it** Try it for real in the sandbox (`git -C FOLDER` runs Git as if you were in FOLDER):
>
> ```bash
> git -C sandbox/clippy commit --allow-empty -m "fixed stuff"
> git -C sandbox/clippy commit --allow-empty -m "chore: try the hook"
> ```
>
> The first is refused with your message, the second passes. Is the error message good enough for a tired colleague at 18:00? Improve it if you like (it is printed by the `echo ... >&2` lines: `>&2` sends a line to the error output).

> [!NOTE]
> **Think** A hook lives on one machine. How would a whole team get the same hook, and what would still let someone skip it (`--no-verify`)? What would you add on the server side?

<p align="center"><img src="assets/divider.svg" alt="" width="100%"></p>

## Part 3 - Release notes without a human: changelog.sh

Open `changelog.sh`. The plumbing is done: it finds the last tag by itself, reads the subject of every commit since, and has a helper `section TITLE REGEX` that prints the commits matching REGEX as a Markdown list, without the `type(scope):` prefix, and prints nothing when no commit matches. The **Features** section is written as the example:

```bash
section "Features" '^feat(\([a-z0-9-]+\))?: '
```

Read it with the cheat sheet: the line starts with `feat`, then an optional scope, then `: `. Your two TODOs: a **Bug Fixes** section (same idea, for `fix`) and a **BREAKING CHANGES** section (any type made of lowercase letters, an optional scope, and a `!` right before the colon). Remove the `#` in front of each TODO line when you fill it in, so it runs.

Run it from the lab folder:

```bash
./changelog.sh
```

When it is right you see:

```text
## Changes since v1.2.0

### BREAKING CHANGES
- rename fields in /stats response

### Features
- add custom aliases

### Bug Fixes
- return 404 for unknown code
- handle empty url
```

`docs`, `chore`, `wip` and `fix stuff` are not there: none of your patterns match them. Does it match what you wrote down in Part 1?

<p align="center"><img src="assets/divider.svg" alt="" width="100%"></p>

## Part 4 (optional) - The version number is a function: next-version.sh

> [!TIP]
> This part is optional. If your time is short, skip to Part 5: `verify.sh` shows the `next-version.sh` lines as `INFO`, and they never make it fail.

Open `next-version.sh`. It already splits the last tag into three numbers (`MA`, `MI`, `PA` for major, minor, patch) and reads the **full** message of every commit since (subject and body, `%B`, so a `BREAKING CHANGE:` line in a body counts). Then it checks the rules from "Before you start", most important first; the first one that matches wins. The **patch** rule is done as the example:

```bash
elif grep -qE '^fix(\(|:)' <<< "$msgs"; then
  echo "$MA.$MI.$((PA+1))"
```

`grep -qE 'regex' <<< "$msgs"` is true when at least one line of the messages matches. `$((PA+1))` is bash arithmetic: the patch number plus one. Your TODOs:

1. **Breaking**: replace `false` with a `grep` that finds a `!` before the colon **or** a line containing `BREAKING CHANGE:`. A regex says "this or that" with `(this|that)`.
2. **Feature**: replace the second `false` with a `grep` that finds a line starting with `feat:` or `feat(`. (Copy the patch line and change one word.)
3. **Minor version**: replace `echo "TODO"` with the new version: same major, minor plus one, patch back to 0.

Run it:

```bash
./next-version.sh
```

For the seeded history it must print `2.0.0`.

> [!NOTE]
> **Think** Check your Part 1 prediction. Was it right? Why does the breaking rule come first, before the feature rule?

When it works, tag a release in the sandbox with the version your script printed:

```bash
git -C sandbox/clippy tag -a v2.0.0 -m "Release 2.0.0"
```

> [!NOTE]
> After this tag, everything on `main` is released, so `./changelog.sh` shows no changes any more. That is correct.

<p align="center"><img src="assets/divider.svg" alt="" width="100%"></p>

## Part 5 - Clean up the history without losing anyone's work

`wip` and `fix stuff` are still in `main`. You never rewrite shared history, but a branch you own is yours.

**Step 1.** In the sandbox, create a branch `cleaned` from `main` and look at what the two bad commits really changed (`git show` displays one commit; use the hashes from your own log):

```bash
cd sandbox/clippy
git switch -c cleaned main
git log --oneline v1.2.0..HEAD
git show <hash of wip>
git show <hash of fix stuff>
```

Decide what a good message is for each, in the `type(scope): subject` format.

**Step 2. Interactive rebase.** It lets you change commits one by one. This command opens your list of commits in the **nano** editor:

```bash
git -c core.editor=nano rebase -i v1.2.0
```

You see one line per commit, oldest first, each starting with `pick`:

```text
pick 1483074 feat(api): add custom aliases
pick dd73ab1 fix: handle empty url
...
pick 5dd179c wip
...
pick a1bb1b7 fix stuff
```

On the `wip` line and on the `fix stuff` line, change the word `pick` to `reword` (move with the arrow keys). Leave every other line exactly as it is. Save and close: `Ctrl+O`, `Enter`, `Ctrl+X`.

Git now stops at each of the two commits and opens nano with the old message. Replace it with your new message, then save and close the same way. Your hook checks every new message, so a bad one is refused. At the end you see `Successfully rebased and updated refs/heads/cleaned.`

**Step 3. Compare the two branches**, then go back to the lab folder:

```bash
git log --oneline main
git log --oneline cleaned
cd ../..
```

Same number of commits, same changes, better messages, and new hashes for the rewritten ones (and everything after them).

> [!WARNING]
> **Break it** Why would doing this on `main` after others cloned it be a disaster? What does a teammate's `git pull` do when the history was rewritten?

> [!TIP]
> **Stuck?**
>
> | You see | It means | Do this |
> |---------|----------|---------|
> | `Permission denied` when you run a script | it is not executable | `chmod +x hooks/commit-msg changelog.sh next-version.sh` |
> | `No such file or directory` for `./verify.sh` or `./changelog.sh` | you are in the sandbox, not the lab folder | `cd ../..` |
> | `syntax error near unexpected token` | a quote or bracket is missing in your line | compare it with the example line right above, character by character |
> | the rebase stopped with `could not apply` or you are lost in it | | `git rebase --abort` puts the branch back as it was; start Step 2 again |
> | a full-screen editor with `~` on the left (vim) | Git opened vim instead of nano | `Esc`, type `:q!`, `Enter`, and use the `-c core.editor=nano` command above |

<p align="center"><img src="assets/divider.svg" alt="" width="100%"></p>

## Part 6 - Prove it

<p align="center"><img src="assets/gifs/verify.gif?v=59200333" width="640" alt="Terminal recording: verify.sh ending with ALL CHECKS PASSED"></p>

From the lab folder, after Part 5 (the sandbox must be on the `cleaned` branch, where you left it):

```bash
./verify.sh
```

It runs your hook against 15 valid and invalid messages, your scripts against the seeded history and against small throwaway repositories (only a fix, a feature, a `BREAKING CHANGE:` footer, only docs), and checks your `cleaned` branch. Each line starts with `PASS` or `FAIL`; a line like `FAIL  rejects: feat:no space` tells you exactly which message your hook got wrong. Keep going until it ends with **ALL CHECKS PASSED (25/25)**. The five `INFO` lines are about the optional Part 4.

<!-- teardown:start (generated by labs.py, do not edit) -->
## Tear down (mandatory)

<p align="center"><img src="assets/gifs/teardown.gif?v=992af1bd" width="640" alt="Terminal recording: teardown.sh then verify-teardown.sh ending with TEARDOWN VERIFIED 1 of 1"></p>

Leftovers keep doors open and pollute the next lab. Removing what you created is part of the job: **prove it is gone**.

Do this **last**, after `verify.sh` is green and your files are pushed (once you tear down, the lab can no longer be verified).

1. Run `./teardown.sh`. It deletes the `sandbox/` repository.
2. Your `hooks/`, `changelog.sh` and `next-version.sh` live in this repository and stay.

Then run the proof:

```bash
./verify-teardown.sh
```

It prints a list of checks and must end with **TEARDOWN VERIFIED**. If it reports leftovers, remove them and run it again.
<!-- teardown:end -->

<!-- submission:start (generated by labs.py, do not edit) -->
## 📬 Submission

Commit and push these files to **your fork**, then submit the **URL of your fork**:

- `hooks/commit-msg` and `changelog.sh` (and `next-version.sh` if you did the optional Part 4), with your TODOs filled in

Open the **Actions** tab of your fork to see the Lab check. Your instructor reads your files and may ask you to explain any line.
<!-- submission:end -->
