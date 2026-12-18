# Contributing to this project

This repository does not accept GitHub pull requests or patches at this time.

For support, navigate to [ [FAQ] Embedded Coder Support Package for Texas Instruments AM13x](https://e2e.ti.com/support/microcontrollers/arm-based-microcontrollers-group/arm-based-microcontrollers/f/arm-based-microcontrollers-forum/1643372/am13e23019-faq-embedded-coder-support-package-for-texas-instruments-am13x)

## For maintainers

- When you change the HSP, update the matching `AGENTS.md` or skill in `.agents/skills/` in the same change.
- Before finishing a change, run `checkDocs` (in the `test` folder). It reports doc paths and function names that do not exist, and absolute paths in shipped code and docs. Fix every finding.
- Release checklist: run `checkDocs` and fix every finding, then check that the tool versions named in the docs match the release.
