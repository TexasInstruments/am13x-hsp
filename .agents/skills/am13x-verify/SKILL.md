---
name: am13x-verify
description: Run, debug and verify an AM13x model on hardware: build and load to the board, debug generated code in Code Composer Studio, PIL (processor-in-the-loop) with TMU, and External Mode (Monitor and Tune over serial XCP). Use when the user asks to run on the LaunchPad, debug in CCS, verify numerical equivalence, or tune parameters live.
---

# AM13x run and verify

Sources: `doc/html/chapter_5_verification_and_validation/verification_and_validation_am13x.html`, `doc/html/chapter_6_examples/pil.html`, `external_mode.html`.

## Build, load and run

Set the model's build action to "Build, load, and run" (see `am13x-model-config`) and build. The loader is `am13x.internal.loadAndRun`. Connect the board by USB first.

## Check that the application runs (UART output)

1. Run `am13x.agent.doctor`. The row `XDS110 LaunchPad` must PASS. The application UART is the "Application/User UART" COM port.
2. Baseline first: if the loop has never worked in this session, build and load the shipped example for the same peripheral and check it with `captureSerial`. If the baseline fails, the problem is the setup or the board, not your model.
3. Build and load your model, then capture what the model should print:

   ```matlab
   r = am13x.agent.captureSerial(Seconds=3, ExpectedLinesPerSecond=1000, ValueRange=[0 4095]);
   ```

   `captureSerial` finds the COM port itself, drops partial lines, and prints PASS or FAIL for data received, line format, line rate and value range. Pass the rate and range your model implies. `LinePattern=` overrides the line format.
4. On 0 bytes, follow the silent-board row in `am13x-troubleshooting`. Try at most two resets, then report.
5. Report each step as verified or not verified: built, loaded, serial output as expected.

## Debug in CCS

1. Build the model (build action "Build" is enough).
2. In CCS: File, Import Projects.
3. Browse to `<model>_ert_rtw/CCS_Project`, select the project spec file, Finish.
4. Right click the project and debug.

The `external_mode_serial_am13e230x` example uses the Debug build configuration. Whether Debug is required for CCS debugging is UNKNOWN.

## Serial connection (PIL and External Mode)

1. Find the COM port in Windows Device Manager, Ports (COM and LPT).
2. Model Hardware Settings, Target Hardware Resources, Connectivity: set the COM port. The baud rate is not a free choice: PIL and External mode use the HAL UART (`/hal_drivers/uart`) of the model's `.syscfg`, and take its baud rate from there at build time. Or in MATLAB:

   ```matlab
   codertarget.data.setParameterValue(bdroot, 'Connection.Serialport', 'COM5')
   ```

   Registry default transport: serial, 115200 baud, `COM1` (`registry/attributes/AM13XDeployerAM13E230x.xml`). COM5 above is only an example; ask the user for the real port.
3. If the connection fails, reset the board and retry (docs, PIL step 2).

## PIL (example `examples/pil/pil_tmu_am13e230x.slx`)

1. Hardware setup and serial settings as above.
2. Check the `.syscfg` is linked (SysConfig Project File); Launch to inspect.
3. Configuration Parameters, Code Generation, Interface, Code Replacement Library: the TMU library `AM13x_TMU` should be selected.
4. Apps, SIL/PIL Manager. SIL/PIL Mode: Processor-in-the-loop (PIL). System Under Test: Select model blocks. Stop Time: Top model. Click Run Verification.
5. Results: Simulation Data Inspector compares PIL against normal mode; the code generation report shows TMU replacements; profiling data gives execution time.
6. Model-level PIL: `examples/pil/pil_top_am13e230x.slx`. Reference model: `tmu_ref_am13e230x.slx`.

## External Mode (example `examples/external_mode/external_mode_serial_am13e230x.slx`)

1. Hardware setup and serial settings as above. The config set uses "XCP on Serial".
2. Click Monitor and Tune on the HARDWARE tab.
3. View signals in the Simulation Data Inspector. Execution-time profiling is available.

Limits from the docs:

- XCP adds CPU load and can drop data over serial. Lower the sample rate if data drops or the connection fails.
- "Measure task execution time" works; enabling "Measure function execution times" breaks External Mode. Use that setting for PIL only.

## SOM boards

Use the `*_SOM.slx` model or point the model at the `*_SOM.syscfg`. The board name stays `AM13E230x`.

## Guardrails

- Do not claim a model ran on hardware unless the build output or the user confirms it. Without a board attached, stop at "Build".
- Ask for the COM port. Do not assume one.
- Change the PIL / External mode baud rate in the SysConfig UART. The Connectivity page has no baud rate field. After a baud change, PIL can time out because Simulink reuses the old firmware; the build then stops with the error `StaleFirmware`. Delete the `<model>_ert_rtw` folder and run again. The `.syscfg` needs exactly one HAL UART on PA0/PA1 (or only one HAL UART) with Rx Interrupt Timeout Ticks 1 to 15; `am13x.internal.configureHostLinkUart` errors otherwise.
