---
name: am13x-model-config
description: Configure a Simulink model for TI AM13E230x or AM13E232x code generation (system target file, hardware board, toolchain, build action, SysConfig file, external mode). Use when creating a new AM13x model, when a model fails to build for the board, or when asked which Configuration Parameters to set.
---

# AM13x model configuration

## When to use

New model for AM13E230x or AM13E232x, or a model that does not build or run on the board. Peripheral blocks: `am13x-peripheral-blocks`. SysConfig details: `am13x-syscfg`.

## When NOT to use

Debugging, PIL or External Mode runs: `am13x-verify`.

## Values read from the shipped example models

Read from `simulink/configSet0.xml` inside `examples/led_toggle_1Hz/led_toggle_1Hz_am13e230x.slx`, `examples/pwm/pwm_adcsoc_am13e230x.slx`, `examples/external_mode/external_mode_serial_am13e230x.slx`, `examples/pil/pil_tmu_am13e230x.slx`. The AM13E232x examples (`led_toggle_1Hz_am13e232x`, `uart_echo_am13e232x`, `adc_uart_print_am13e232x`, `pwm_adcsoc_am13e232x`) differ only in `HardwareBoard`, `Toolchain` and `SysConfig.ProjectFile`:

| Parameter | Value |
|---|---|
| `SystemTargetFile` | `ert.tlc` |
| `HardwareBoard` | `AM13E230x` (`AM13E232x` for that board) |
| `HardwareBoardFeatureSet` | `EmbeddedCoderHSP` |
| `Toolchain` | `TI ARM Clang Compiler AM13x | gmake` (both boards) |
| `SysConfig.ProjectFile` | `<model>.syscfg`, relative, next to the `.slx` |
| BuildAction | "Build, load, and run" (led, pwm_adcsoc, pil_tmu); "Build" (external_mode) |
| BuildConfiguration | "Faster Runs" (led, pwm_adcsoc, pil_tmu); "Debug" (external_mode) |

The lowest sample time becomes the SysTick period (see `examples/led_toggle_1Hz/AGENTS.md`). `pwm_adcsoc` uses a fixed step of 0.001.

External Mode models also use `ExtMode.Configuration="XCP on Serial"`, `ExtModeMexFile=ext_xcp`, `ExtModeStaticAllocSize=1000000`, `TargetLang=C`, `CodeInterfacePackaging=Nonreusable function`. PIL models also set `GenCodeOnly=on` in the shipped file.

## Workflow

1. Easiest and safest: copy the nearest example model and its `.syscfg` together, rename both, then `am13x.setSyscfgPath(newModel, 'new.syscfg')`.
2. From scratch: set the four parameters above with `set_param` on the model, then link the `.syscfg`.
3. Build configurations offered in the HSP: Faster Builds, Faster Runs, Debug, Specify.
4. Build with the Simulink Build button or `slbuild(model)`. Generated code lands in `<model>_ert_rtw/`; the CCS project is `<model>_ert_rtw/CCS_Project`.

## Guardrails

- Never use a system target file other than `ert.tlc`.
- The board name is the same for LaunchPad and SOM; only the `.syscfg` differs (`*_SOM.syscfg`).
- Changing `HardwareBoard` does not change the toolchain or the `.syscfg`. Set the matching toolchain and a `.syscfg` for that device (`--device AM13E232N9` for `AM13E232x`), or start with `am13x.agent.newModel(name, folder, Board=...)`.
- If `set_param` rejects a value, read the same parameter from an example with `get_param(exampleModel, '<name>')` instead of guessing.
- Open `.slx` files with MATLAB. An `.slx` is a zip; do not extract it into the repo.
