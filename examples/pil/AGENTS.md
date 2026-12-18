# pil

Models: `pil_tmu_am13e230x.slx` (LaunchPad), `pil_tmu_am13e230x_SOM.slx` (SOM, linked to `pil_tmu_am13e230x_SOM.syscfg`), `pil_top_am13e230x.slx` (Model block PIL), `tmu_ref_am13e230x.slx` (referenced model).

- Shows processor-in-the-loop with the TMU (trigonometric math unit) code replacement library `AM13x_TMU`. PIL runs the generated code on the board and compares it with the Simulink simulation.
- `.syscfg`: `/drivers/gpio`, instance `GPIO_GRP_0`, pin `PIN_0`, and `/hal_drivers/uart`, instance `APP_UART_HAL_0` (UC4, PA0 TX, PA1 RX, 115200 baud, Rx Interrupt Timeout Ticks 8) for the PIL serial link. `src/rtiostream_serial_am13x.c` takes the UART from it (`am13x.internal.configureHostLinkUart`) and the host baud follows. The timeout ticks must be 1 to 15 (the SysConfig default 16 turns the timeout off and PIL times out). No ADC or PWM.
- Config: `GenCodeOnly=on`, "Build, load, and run", "Faster Runs", `TargetLang=C`.
- Step by step (serial settings, SIL/PIL Manager, results): `.agents/skills/am13x-verify/SKILL.md`.
- If the PIL connection fails, reset the board and retry.
- Doc: `doc/html/chapter_6_examples/pil.html`.
