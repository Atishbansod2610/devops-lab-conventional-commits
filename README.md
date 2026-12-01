<p align="center"><img src="assets/banner.svg" alt="Conventional Commits: Release Notes From Chaos" width="100%"></p>

| | |
|-|-|
| **Time** | 90 min |
| **Cost** | free |
| **You need** | Git and bash in your Ubuntu environment |

## How this lab works

1. **Fork** this repository to your own GitHub account (button at the top right).
2. Clone **your fork** in your Ubuntu environment (WSL on Windows, your OrbStack machine on Mac).
3. Read the lab below (the same text is in [`LAB.md`](LAB.md)) and follow the mission. A word in angle brackets in a command, like `<handle>` or `<id>`, is a placeholder: replace it, brackets included, with your own value.
4. Commit the files the lab asks for. There is no questionnaire: your files and your fork are the submission.
5. Commit and push. Open the **Actions** tab of your fork (click *I understand my workflows, go ahead and enable them* the first time). The **Lab check** shows what is still missing.
6. When the check is green, **submit the URL of your fork** in the course platform.

> [!NOTE]
> The check only looks at the files the lab asks you to commit. Your instructor reads your work and may ask you to explain any line.

<p align="center"><img src="assets/divider.svg" alt="" width="100%"></p>

**In short:** a messy Git history makes release notes impossible to write. You switch on a ready-made script that refuses bad commit messages, generate release notes with another ready-made script (and add one line to it), and clean up two bad commits yourself.

| You start with | You finish with |
|----------------|-----------------|
| a Clippy repository whose history has messages like `wip` and `fix stuff` | a hook that refuses bad messages, release notes that write themselves, a cleaned-up branch, and a green `verify.txt` |

## 🎬 The situation

<p align="center"><img src="assets/gifs/situation.gif?v=65aae16a" width="300" alt="Commit messages becoming a changelog and a version number"></p>

Every release, someone reads 200 commits by hand to write the release notes, and still nobody can say whether the release is a patch, a minor or a major. The notes the product owner sees look like this:

```text
 - wip
 - fix stuff
 - update
 - asdf
```

The fix is a **rule** for commit messages, so that a computer can read the history and write the notes for you.

> [!IMPORTANT]
> **Your mission**
> - Learn the Conventional Commits format by reading real history
> - Switch on a **commit-msg hook** that refuses bad commit messages, and watch it work
> - Generate release notes from the history with `changelog.sh`
> - Clean up a messy branch without losing a single commit

**Time:** 90 min | **Cost:** free | **You need:** Git and bash in your Ubuntu environment

> [!NOTE]
> **No programming in this lab.** The three scripts (`hooks/commit-msg`, `changelog.sh` and `next-version.sh`) are **ready**. You switch them on, run them and read what they do. Inside them you will see lines like `^fix(\([a-z0-9-]+\))?: `. That is a **regular expression**, or **regex** for short: a pattern that describes what a piece of text looks like. Each regex in the scripts has a comment that says in plain words what it matches. In Part 3 you learn to read **one** regex, piece by piece, and you copy one line with two words changed. That is all the regex in this lab.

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

1. Which commits follow the format `type(scope): subject`? Which do not?
2. Write down, for **each** unreleased commit, what kind of change you think it is (new feature, bug fix, docs, chore...) and whether a customer would notice it.
3. Which one would break existing users of the API? How could you tell from its message?
4. Use the version table in "Before you start": in one sentence each, what do `feat`, `fix` and `!` mean for the version number?

> [!NOTE]
> **Predict** If you released today, which version would it be: 1.2.1, 1.3.0 or 2.0.0? Write your prediction. The optional Part 4 shows the answer.

<p align="center"><img src="assets/divider.svg" alt="" width="100%"></p>

## Part 2 - Switch on the gatekeeper: a commit-msg hook

A **hook** is a script Git runs by itself at a certain moment. Git runs `commit-msg` just before saving a commit, and gives it the message. If the script says no, the commit is refused. That is how a team stops `fixed stuff` from ever entering the history.

The hook is ready in `hooks/commit-msg`. Show it with `cat hooks/commit-msg` and read the comments: it takes the first line of the message and checks that it has the shape `type(scope): subject` from the table in "Before you start".

**Try it by hand** first, from the lab folder, with a message that must fail and one that must pass:

```bash
echo "fixed stuff" > /tmp/m && hooks/commit-msg /tmp/m; echo "exit code: $?"
echo "fix(api): handle empty url" > /tmp/m && hooks/commit-msg /tmp/m; echo "exit code: $?"
```

The first one prints:

```text
Commit message rejected.
  expected: type(scope): subject   for example: fix(api): handle empty url
  types:    feat fix docs style refactor perf test build ci chore revert
  got:      fixed stuff
exit code: 1
```

and the second only `exit code: 0` (0 means "success" for every program).

> [!NOTE]
> **Predict** Before you try them: which of these will the hook accept? `Feat: capital`, `feat:no space`, `docs: fix typo`, `fix(): empty scope`. Write your guesses, then test each one with the first command above, changing only the text between the quotes.

<details>
<summary>Show the answer</summary>

Only `docs: fix typo` is accepted. `Feat` has a capital letter, `feat:no space` has no space after the colon, and `fix()` has brackets with nothing inside.

</details>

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
> The first is refused, the second passes. Is the error message clear enough for a tired colleague at 18:00?

> [!NOTE]
> **Think** A hook lives on one machine. How would a whole team get the same hook, and what would still let someone skip it (`--no-verify`)?

<p align="center"><img src="assets/divider.svg" alt="" width="100%"></p>

## Part 3 - Release notes without a human: changelog.sh

`changelog.sh` is ready too. It finds the last tag by itself, reads every commit message since, and sorts them into sections by their type. Run it from the lab folder:

```bash
./changelog.sh
```

You see:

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

> [!NOTE]
> **Think** `docs: update README`, `chore(deps): bump fastapi`, `wip` and `fix stuff` are not in the notes. Which two of them would be **lost** from the notes even though they may be real changes, and what does that tell you about writing good messages?

**Read one regex.** Open `changelog.sh` in the nano editor:

```bash
nano changelog.sh
```

Near the end (scroll with the arrow keys) you find this line:

```bash
section "Features" '^feat(\([a-z0-9-]+\))?: '
```

It means: "put every commit whose message matches this regex under the title **Features**". The regex is the part between the single quotes. Read it from left to right, next to a real message, `feat(api): add custom aliases`:

| Piece of the regex | Means | In `feat(api): add custom aliases` |
|--------------------|-------|-------------------------------------|
| `^` | the line starts here | (nothing yet, it is the start) |
| `feat` | exactly these letters | `feat` |
| `\(` and `\)` | a real bracket character (the `\` in front says "I mean the bracket itself") | `(` and `)` |
| `[a-z0-9-]+` | one or more lowercase letters, digits or dashes | `api` |
| `(` ... `)?` | brackets **without** `\` group pieces together, and the `?` after them makes the whole group optional | the `(api)` part: it may be missing, so `feat: add qr codes` matches too |
| `: ` | a colon and one space | `: ` |

**Copy one line.** The notes have no section for documentation. Add one: still in nano, go to the comment `Part 3, "Copy one line"` near the end, and type this line right below it. It is the Features line with `Features` changed to `Documentation` and `feat` changed to `docs`:

```bash
section "Documentation" '^docs(\([a-z0-9-]+\))?: '
```

Save and close nano (`Ctrl+O`, `Enter`, `Ctrl+X`), and run `./changelog.sh` again. A new section appears at the end:

```text
### Documentation
- update README
```

> [!NOTE]
> **Predict** Use the table: would a commit `docs(api): fix a typo` appear under Documentation? And `Docs: fix a typo`?

<details>
<summary>Show the answer</summary>

`docs(api): fix a typo` appears: the `(api)` part is optional, and it is there. `Docs: fix a typo` does not: the regex says `docs` in lowercase, and `D` is not `d`.

</details>

<p align="center"><img src="assets/divider.svg" alt="" width="100%"></p>

## Part 4 (optional) - The version number is a function: next-version.sh

> [!TIP]
> This part is optional and short. If your time is short, skip to Part 5.

`next-version.sh` applies the version table from "Before you start" to the history: a breaking change means a new major version, a `feat` a new minor, only `fix` a new patch. Run it:

```bash
./next-version.sh
```

It prints `2.0.0`.

> [!NOTE]
> **Think** Check your Part 1 prediction. Was it right? Read its comments with `cat next-version.sh`: why does the breaking rule come before the feature rule?

Then tag the release in the sandbox with the version the script printed:

```bash
git -C sandbox/clippy tag -a v2.0.0 -m "Release 2.0.0"
```

> [!NOTE]
> After this tag, everything on `main` is released, so `./changelog.sh` shows no changes any more. That is correct.

<p align="center"><img src="assets/divider.svg" alt="" width="100%"></p>

## Part 5 - Clean up the history without losing anyone's work

`wip` and `fix stuff` are still in `main`. You never rewrite shared history, but a branch you own is yours.

**Step 1.** In the sandbox, create a branch `cleaned` from `main` and look at what the two bad commits really changed (`git show` displays one commit. Use the hashes from your own log, without the `<` and `>`, for example `git show 5dd179c`):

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

Newer versions of Git (for example on Ubuntu 26.04) put a `#` before each message, like `pick 5dd179c # wip`. That is the same list; leave the `#` where it is.

On the `wip` line and on the `fix stuff` line, change the word `pick` to `reword` (move with the arrow keys). Leave every other line exactly as it is. Save and close: `Ctrl+O`, `Enter`, `Ctrl+X`.

Git now stops at each of the two commits and opens nano with the old message. Replace it with your new message, then save and close the same way. At the end you see `Successfully rebased and updated refs/heads/cleaned.`

The hook checks every new message. If it refuses one, you see `Commit message rejected.` and Git pauses the rebase. Nothing is lost: fix the message, then continue:

```bash
git -c core.editor=nano commit --amend
git -c core.editor=nano rebase --continue
```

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
> | `./changelog.sh` prints `syntax error` or `unexpected EOF` | a quote is missing in the line you added | compare it with the Features line, character by character: two `"` and two `'` |
> | a commit you expected to pass is refused | the hook found a small difference (a capital letter, no space after the colon) | read the `got:` line of the message and compare it with `expected:` |
> | `No such file or directory` for `./verify.sh` or `./changelog.sh` | you are in the sandbox, not the lab folder | `cd ../..` |
> | `Commit message rejected.` in the middle of the rebase | your new message does not follow the format | the two commands at the end of Step 2 (`commit --amend`, then `rebase --continue`) |
> | the rebase stopped with `could not apply` or you are lost in it | | `git rebase --abort` puts the branch back as it was; start Step 2 again |
> | a full-screen editor with `~` on the left (vim) | Git opened vim instead of nano | `Esc`, type `:q!`, `Enter`, and use the `-c core.editor=nano` command above |

<p align="center"><img src="assets/divider.svg" alt="" width="100%"></p>

## Part 6 - Prove it

<p align="center"><img src="assets/gifs/verify.gif?v=d4f745a7" width="640" alt="Terminal recording: verify.sh ending with ALL CHECKS PASSED"></p>

From the lab folder, after Part 5 (the sandbox must be on the `cleaned` branch, where you left it), run the checker and save its output in a file:

```bash
./verify.sh | tee verify.txt
```

It tries the hook with 15 good and bad messages, runs the scripts, and checks your `cleaned` branch. Each line starts with `PASS` or `FAIL`. It must end with **ALL CHECKS PASSED (25/25)**. The `INFO` lines are extras (your Documentation section from Part 3, and what `next-version.sh` computes): they never make it fail.

If a `FAIL` line mentions `cleaned`, go back to Part 5. If another line fails, a script was changed by accident: `git diff` shows what changed.

Then commit and push `verify.txt` (and `changelog.sh`, if you added the Documentation line):

```bash
git add verify.txt changelog.sh
git commit -m "docs: verify output"
git push
```

Your commit message follows the rule too.

<!-- teardown:start (generated by labs.py, do not edit) -->
## Tear down (mandatory)

<p align="center"><img src="assets/gifs/teardown.gif?v=992af1bd" width="640" alt="Terminal recording: teardown.sh then verify-teardown.sh ending with TEARDOWN VERIFIED 1 of 1"></p>

Leftovers keep doors open and pollute the next lab. Removing what you created is part of the job: **prove it is gone**.

Do this **last**, after `verify.sh` is green and your files are pushed (once you tear down, the lab can no longer be verified).

1. Run `./teardown.sh`. It deletes the `sandbox/` repository.
2. The scripts and `verify.txt` live in this repository and stay.

Then run the proof:

```bash
./verify-teardown.sh
```

It prints a list of checks and must end with **TEARDOWN VERIFIED**. If it reports leftovers, remove them and run it again.
<!-- teardown:end -->

<!-- submission:start (generated by labs.py, do not edit) -->
## 📬 Submission

Commit and push these files to **your fork**, then submit the **URL of your fork**:

- `verify.txt`: the output of `./verify.sh`, ending with ALL CHECKS PASSED

Open the **Actions** tab of your fork to see the Lab check. Your instructor reads your files and may ask you to explain any line.
<!-- submission:end -->
