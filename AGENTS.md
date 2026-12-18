# AM13x Embedded Coder support package (HSP)

Simulink models to C code for TI AM13E230x (Cortex-M33, LP-AM13E230 LaunchPad or SOM) and AM13E232x (LP-AM13E232 LaunchPad). Only facts that cannot be found by reading code are listed here. Details are in `.agents/skills/`.

## Session hygiene (read first)

- Your MATLAB (for example the MATLAB MCP server) is a separate process from the user's MATLAB. Setup run in the user's MATLAB does not change yours. `savepath` only affects MATLAB sessions started later, and `setx` variables only reach processes started later.
- First command in any session: `am13x.agent.doctor`. It prints PASS, WARN or FAIL with the fix for each failure.
- If it fails on path, environment variables or registration, run `am13x.agent.refreshSession`, then `doctor` again. This repairs only your session and saves nothing.
- Symptoms of a stale session: `Toolchain ... is not registered`, `System object name '...' cannot be found`, relative `.syscfg` paths resolving to an old folder.
- Use absolute paths when calling HSP functions. The MATLAB working folder may not be what you think.
- If a restart of MATLAB is needed, ask the user.

## Autonomy

- If the HSP is not set up, run `am13x.agent.setupAuto(DryRun=true)` yourself. One install of each required tool means run `am13x.agent.setupAuto()`. Ask the user only when it reports `needsInput` or `missing`, and list the candidates. Details: `.agents/skills/am13x-setup/SKILL.md`.
- Do not hand-edit `hsp_am13x_config.json` unless asked.

## Model settings (all shipped examples use these)

- System target file: `ert.tlc`
- Hardware board: `AM13E230x` (same value for LaunchPad and SOM models) or `AM13E232x`. The board decides the SDK folders, the device headers and the toolchain.
- Toolchain: `TI ARM Clang Compiler AM13x | gmake` for both boards (the compiler settings do not depend on the series). IAR and GCC exist for `AM13E230x` only.
- The TI ARM Clang toolchain file has nothing that depends on the device. The SDK library folders, the device library and the linker `.cmd` of the board are added to the link by `am13x.onAfterCodegenHook` (`am13x.internal.sdkLinkFlags`), and to CCS projects by `createProjectSpecFile`. Do not put them back into the toolchain.
- Board facts (SDK variable, SDK folders, SysConfig device, default `.syscfg`) are in one table: `am13x.internal.seriesInfo`. Add a series there, not in each function.
- Do not guess other target names. If a model is not configured like this, copy the config set from an example model, or follow `am13x-model-config`.

## New models and model hygiene

- Start a new model with `am13x.agent.newModel(name, folder)`. It has the settings above, a linked copy of a template `.syscfg`, and no blocks or annotations from the template. `Template=` picks the example whose peripherals you need. `Board="AM13E232x"` makes a model for that board with its default `.syscfg` (`examples/default_am13e232x.syscfg`, LED and clock only); add the peripherals in SysConfig first. There are no AM13E232x examples yet.
- Do not copy an example by hand. Leftover wires, annotations and far-away blocks come from that.
- Before building, run `am13x.agent.checkModel(model)` (add `ExpectedSampleTime=` when the request states a rate). Fix every FAIL. Read every WARN.
- Done means: `checkModel` has no FAIL, the model builds, and you observed the behaviour on the board. Report each step as verified or not verified.
- State your reading of any unit or rate up front, for example "2 Hz means two blinks per second".

## SysConfig link

- Every model needs one `.syscfg` file linked in its config set: parameter `SysConfig.ProjectFile`.
- Set it with `am13x.setSyscfgPath(model, 'file.syscfg')` (run from the model folder, the file must exist), read it with `am13x.getSyscfgPath(model)`.
- A relative path is resolved against the folder of the `.slx` (`am13x.parameters.resolveSyscfgPath`). Keep the `.syscfg` next to the model and use relative paths.
- Peripheral blocks take an `Instance` (or `Pin`) parameter that must equal a `$name` in that `.syscfg`, for example `APP_ADC_0`, `APP_UART_0`, `LED4`. A block does not create the peripheral; SysConfig does.
- Block parameters are checked against `<syscfg name>_syscfg_out/syscfg_all_params.json`, written by `am13x.syscfgExport.build(syscfgFile)`.

## SysConfig edit rule

The header of every shipped `.syscfg` says: do not edit directly, use the SysConfig MCP server. If you have that server, use it. If not, do not hand-edit; ask the user to open SysConfig (Hardware Settings, Target Hardware Resources, SysConfig, Launch) or start from the nearest example `.syscfg` (`examples/*/AGENTS.md`).

## Where to go

| Task | Skill (read the file) |
|---|---|
| Install the HSP, set tool paths | `.agents/skills/am13x-setup/SKILL.md` |
| Create or fix model configuration | `.agents/skills/am13x-model-config/SKILL.md` |
| Use GPIO, ADC, PWM, UART blocks | `.agents/skills/am13x-peripheral-blocks/SKILL.md` |
| Link or change the `.syscfg` | `.agents/skills/am13x-syscfg/SKILL.md` |
| Debug in CCS, PIL, External Mode, run on the board | `.agents/skills/am13x-verify/SKILL.md` |
| An error message, or a board that stays silent | `.agents/skills/am13x-troubleshooting/SKILL.md` |

Block list: `blocks/AGENTS.md`. Starting points: `examples/<name>/AGENTS.md`. Registry XML (config-set names, serial defaults): `registry/AGENTS.md`.

## Repo hygiene

- Work in the user's folder, not in this repo. Leave no `slprj/`, `*_ert_rtw/` or `*_syscfg_out/` here; `am13x.agent.doctor` warns when it finds them.
- No absolute paths in anything you add to the HSP (code, docs, helper scripts). Use the package root (`am13x.internal.getRootDir`), the model folder, or an argument. Tool setup and detection code and the examples are the only places that name install folders.
- Undo path changes the user did not ask for.

## When you modify the HSP

- Update the matching `AGENTS.md` or skill in the same change, so the next agent and the next maintainer read true instructions.
- A new public function goes in `+am13x/+agent` or the existing package folders with a help text, and gets a line here or in a skill.
- Setup and removal share one folder list: `am13x.setup.hspPathList`. Change it there, not in the scripts.
- Run `checkDocs` (folder `test`) before finishing. It fails on doc paths or function names that do not exist, and on absolute paths in shipped files.

## Do not

- Do not edit `*_syscfg_out/`, `*_ert_rtw/` or `*.slxc`; they are generated.
