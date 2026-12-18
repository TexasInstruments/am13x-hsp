---
name: am13x-troubleshooting
description: Error message to cause to fix for the AM13x HSP. Use when a build or block reports "Toolchain ... is not registered", "System object name ... cannot be found", an unknown Instance or Pin, a missing SysConfig JSON, a UART HAL PA0/PA1 warning, "no XDS110 is connected", or when the board is silent after loading.
---

# AM13x troubleshooting

First run `am13x.agent.doctor`. It covers the first four rows and prints the fix.

| Message or symptom | Cause | Fix |
|---|---|---|
| `Toolchain 'TI ARM Clang Compiler AM13x \| gmake' is not registered` | Your MATLAB session started before setup, or setup ran in another MATLAB process. | `am13x.agent.refreshSession`, then `am13x.agent.doctor`. If setup was never run, `am13x.agent.setupAuto(DryRun=true)`. |
| `System object name 'am13xAdcRead' cannot be found` (any `am13x*` System object) | The HSP folders are not on this session's path. | `am13x.agent.refreshSession`. |
| `toolchain already registered` warnings | Two HSP copies are on the path. | `doctor` shows `Single HSP root` FAIL with both folders. `rmpath(strjoin(am13x.setup.hspPathList('<extra root>'), pathsep))`, then `refreshSession`. |
| Relative `.syscfg` resolves to an old or wrong folder | A relative path is resolved against the folder of the `.slx`. A stale session or a copied model can point at the previous location. | Keep the `.syscfg` next to the model and link it with `am13x.setSyscfgPath` from the model folder. `am13x.agent.checkModel(model)` prints the resolved file. Prefer `am13x.agent.newModel`. |
| `The parsed SysConfig JSON does not exist yet` | `<syscfg name>_syscfg_out/syscfg_all_params.json` has not been generated. | `am13x.syscfgExport.build('<file>.syscfg')`. It also runs at the start of every build. |
| Block reports an unknown `Instance` or `Pin` | The block's `Instance` / `Pin` value is not a `$name` in the linked `.syscfg`. | `checkModel` lists the block and value. Use a name that exists, or add the peripheral through SysConfig (`am13x-syscfg`). |
| `No SysConfig file is set for this model yet` | The model's config set has no `SysConfig.ProjectFile`, often because `HardwareBoard` was not `AM13E230x` or `AM13E232x`. | `checkModel` shows `Configuration` and `SysConfig link`. Fix the board, then `am13x.setSyscfgPath`. |
| `UART HAL "..." uses PA0/PA1` (warning) | A HAL UART on PA0/PA1 shares the LaunchPad debug COM pins. Fine in Normal mode. | In PIL or External mode it is an error: `DebugPinConflict`. Use other pins in SysConfig, or switch the simulation mode. |
| `PIL and External mode need a HAL UART in the SysConfig file` / `no SysConfig data was found` | The model's `.syscfg` has no `/hal_drivers/uart` instance; the serial driver takes its UART from it. | Add the HAL UART on PA0 (TX) and PA1 (RX), or start from the `examples/pil` or `examples/external_mode` `.syscfg`. Then `am13x.syscfgExport.build`. |
| `Rx Interrupt Timeout Ticks is 16` (`configureHostLinkUart:RxTimeout`), or PIL / External mode times out after the board is flashed | The SysConfig default of 16 does not fit the 4-bit UART timeout field, so the timeout is off and short packets never reach the application. | Set Rx Interrupt Timeout Ticks to 8 on the HAL UART. |
| `Error -260 ... no XDS110 is connected` while loading | Windows cannot see the LaunchPad, or another program holds the probe. | `doctor` row `XDS110 LaunchPad` WARN means no COM port is visible: replug USB, try another cable or port. Close CCS debug sessions and other CCS scripting runs. |
| Build succeeds, loads, but `am13x.agent.captureSerial` receives 0 bytes | The core did not start after loading, the wrong port is open, another program holds the port, or the UART pins do not match the `.syscfg`. | 1. Run the shipped example for the same peripheral first, as a baseline. 2. Ask the user to press the reset button on the LaunchPad, then capture again. If it now sends data, report that the loader did not start the application. 3. Check `doctor` for the XDS110 COM ports. The application UART is the "Application/User UART" port, the other is the auxiliary port. Do not try more than two resets. Then report what you tried. |
| Serial lines arrive but do not match the expected format | Wrong baud rate, or a block format differs from what you assumed. | Print `result.lines(1:5)` from `captureSerial`. Compare with the example's `AGENTS.md`. |
| `slprj/` or `*_ert_rtw/` appears in the HSP repo | A build or diagram update ran with the HSP as the working or cache folder. | Delete them. `Simulink.fileGenControl('set','CacheFolder',<your folder>,'CodeGenFolder',<your folder>,'createDir',true)` and work in your own folder. |
| Link fails with `cannot find file lib<device>_m33_ti_arm_clang.a` or unresolved `DL_*`, `Device_Init`, `interruptVectors` | The SDK was not built for the board's series. The link takes `<SDK>/build/<series>/lib/<Debug or Release>` from the board (`am13x.internal.sdkLinkFlags`), for example `build/am13e232x` for `AM13E232x`. | Build the SDK for that series: `gmake all TI_SDK_DEVICE=<series>` in the SDK folder (series: `am13e230x`, `am13e232x`). `Debug` build configuration links `Debug` libraries, the others link `Release`. |
| Diagram update fails on `pil_top_am13e230x` or a model with referenced models | The referenced model builds first, and that build failed. | Read the first error from the referenced model's build, not the top model's. |

## When none of this fits

Report to the user: the exact message, the output of `am13x.agent.doctor`, the output of `am13x.agent.checkModel(model)`, and what you already tried. Do not edit `hsp_am13x_config.json` or the registry XML to work around it.
