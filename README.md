# CKA-PREP

## Introduction
This repository contains hands-on labs aligned with the CKA video playlist:
https://www.youtube.com/watch?v=-rs3AoAVyXE&list=PLkDZsCgo3Isr4NB5cmyqG7OZwYEx5XOjM&index=3

- Question numbers align with the videos.
- Some questions include slight differences (resource names, namespaces, naming, etc.) to better match exam-style wording — read each question carefully.

## Repository structure
Each question has its own folder named `Question-X` (where X is the question number). A typical question folder contains:

- `Question.bash` or `Questions.bash` — The question text and a link to the associated video.
- `LabSetUp.bash` — Executable bash script to prepare the Killercoda lab environment.
- `SolutionNotes.bash` — Supplemental notes and hints to reach the solution.
- `validate.sh` - Shell script to validate your exam in the test environment.

## TUI launcher
This repo now includes a terminal launcher at `./cka-prep-tui.sh` that:

- Discovers every `Question-*` folder automatically
- Handles both `Question.bash` and `Questions.bash`
- Auto-runs `chmod +x` on question scripts before execution
- Lets you load the question text, run lab setup, run validation, and view solution notes from one menu

Start the TUI:

```bash
./cka-prep-tui.sh
```

Optional non-interactive commands:

```bash
./cka-prep-tui.sh --list
./cka-prep-tui.sh --question 1 --action show
./cka-prep-tui.sh --question 1 --action setup
./cka-prep-tui.sh --question 1 --action validate
./cka-prep-tui.sh --question 1 --action notes
./cka-prep-tui.sh --question 1 --action chmod
```

## How to use in Killercoda
1. Open the CKA playground: https://killercoda.com/playgrounds/scenario/cka
2. Clone this repo:
   ```
   git clone https://github.com/CameronMetcalfe22/CKA-PREP
   ```
3. Launch the TUI and select the question you want to work on:
   ```
   ./CKA-PREP/cka-prep-tui.sh
   ```
   The launcher will enable execute permissions automatically before running scripts.
4. Run the setup action for the selected question.
5. Allow the script to complete — once finished, the Killercoda lab will be set up and ready for you to tackle the question.

Manual flow is still available if you want it:

```bash
chmod +x CKA-PREP/Question-1/LabSetUp.bash
./CKA-PREP/Question-1/LabSetUp.bash
```

Change `Question-1` to the question number you want (for example, `Question-8`).

## Questions
Each `Question-X` folder contains the lab task under `Question.bash` or `Questions.bash`, including a link to the corresponding youtube video. Note that the lab files may intentionally vary in names, namespaces, or resource identifiers compared to the video — this is to align more closely with typical exam phrasing. Always treat the question text in the repo as the authoritative task.

## Validate Your Answers
Once you have completed solving the question, use the TUI validate action or run the validator manually:

```bash
chmod +x validate.sh
./validate.sh
```

## Solution Notes
Solution notes provide supplemental guidance and encourage exam-appropriate approaches (for example, preferring `kubectl patch` over `kubectl edit` when applicable). They are not the only way to reach a solution but can be helpful if you get stuck.

## Recommendations
- Most labs can run concurrently in the same Killercoda session.
- Some labs (for example, `Question-14`) modify or break cluster components; for those it's recommended to start a fresh Killercoda session before running the lab.
- Read each question carefully for small differences from the video (namespaces, resource names, etc.).
