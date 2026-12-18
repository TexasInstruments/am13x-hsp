---
name: am13x-setup
description: Install, repair or check the TI AM13x Embedded Coder support package (HSP) in MATLAB. Finds CCS, compilers, SDK and SysConfig, runs setup, fixes a stale MATLAB session, and uninstalls. Use when the user asks to install, set up, configure tool paths, reinstall or remove the AM13x HSP, or when a build says a toolchain is not registered.
---

# AM13x HSP setup

For model settings use `am13x-model-config`.

## Check first

Run `am13x.agent.doctor`. It prints PASS, WARN or FAIL per check, with the fix for each failure. If nothing fails, setup is done: stop.

## Stale session

If `doctor` fails on path, environment variables or registration but the tool folders pass, run `am13x.agent.refreshSession`. It repairs only this MATLAB session and saves nothing. Setup run in another MATLAB (for example the user's) does not change your session.

## Run setup yourself

Do not ask the user for paths that can be detected.

1. Run `am13x.agent.setupAuto(DryRun=true)`. It detects CCS, TI ARM Clang, SDK, SysConfig, IAR and GCC ARM and prints what it would use.
2. `status` is `dryRun`: each required tool has one install (or `hsp_am13x_config.json` already names one of several). Run `am13x.agent.setupAuto()`. It runs `hsp_am13x_setup_cli`, refreshes the session and runs `doctor`.
3. `status` is `needsInput`: more than one install of a required tool. Ask the user which one, listing the candidates in `result.message`.
4. `status` is `missing`: a required tool was not found. Tell the user which one, and ask for its folder or for it to be installed.

Setup changes the user's saved MATLAB path (`savepath`), user environment variables (`setx`) and `hsp_am13x_config.json`. That is what asking for setup means. Say what you ran and what it chose.

Manual form, for paths the user gave you:

```matlab
hsp_am13x_setup_cli(MCUSDKPath='<sdk folder>', SysConfigPath='<sysconfig folder>', ...
    CCSPath='<ccs folder>', TIARMClangPath='<ti-cgt-armllvm folder>')
```

Other options: `GCCARMPath`, `IARRootPath` (the ARM toolchain is taken as `<IARRootPath>/arm`). Paths left out come from `hsp_am13x_config.json`. `hsp_am13x_setup` is the interactive version.

## Version warnings

`am13x.setup.checkToolVersions` compares the chosen SDK, SysConfig, CCS, TI ARM Clang and IAR with the newest SDK installed next to the chosen one (that SDK's `package.tirex.json` and `imports_*.mk` name the versions it needs). `hsp_am13x_setup_cli` prints a warning when something is older; setup still continues. `hsp_am13x_setup` also offers detected newer tools when the saved JSON is older, shows the warning in the dialog, and shows a warning dialog after the user submits the paths. Launching or creating a `.syscfg` in SysConfig checks the registered SysConfig against the SDK (`am13x.internal.checkSysConfigVersion`) and says which version to install, or to run `hsp_am13x_setup` when it is already installed. GCC ARM is not checked.

## Remove

`hsp_am13x_remove`.

## Tools the HSP needs (README prerequisites)

Code Composer Studio 21.1.0, TI ARM Clang v5.1.1.LTS, GCC Arm 15.2.rel1, IAR 9.70.1 (optional toolchains), AM13E2X SDK 26.02.00, SysConfig 1.29.1, MATLAB R2024b to R2026b, MinGW-w64.

The versions the SDK was validated with are in its `package.tirex.json`; `am13x.setup.checkToolVersions` reads them. If a file in the package names a different version from this list, report the mismatch to the user instead of picking one.

## Guardrails

- Detect first (`setupAuto`). Ask only on ambiguity or a missing tool. Never invent a path.
- After setup, run `am13x.agent.doctor` and report its result. Do not call setup done without it.
- `syscfgFileCreateCallback` needs the environment variable `SYSCFG_ROOT`, and an SDK variable (`COM_TI_AM13E230X_SDK_INSTALL_DIR` or `COM_TI_AM13E232X_SDK_INSTALL_DIR`, both set to the same SDK folder) for the SDK `product.json`. Both come from setup. If creating a `.syscfg` fails in a session started before setup, run `am13x.agent.refreshSession`.
- Do not change `hsp_am13x_config.json` by hand unless the user asks. Setup writes it.
- The folder the HSP is installed in must not contain spaces. Setup stops with a message if it does.
