# led_toggle_1Hz

Models: `led_toggle_1Hz_am13e230x.slx` (AM13E230x LaunchPad), `led_toggle_1Hz_am13e230x_SOM.slx` (SOM), `led_toggle_1Hz_am13e232x.slx` (AM13E232x LaunchPad, TI Clang `TI ARM Clang Compiler AM13x | gmake`). Each has its own `.syscfg` of the same name; the SOM model is linked to `led_toggle_1Hz_am13e230x_SOM.syscfg`.

The AM13E232x model has the same blocks as the 230x one. Only the board, toolchain and `.syscfg` differ: `.syscfg` device `AM13E232N9` / `LQFP128`, LEDs `LED4` on `PD1` and `LED5` on `PD0` (as in the SDK 232x LaunchPad examples). **Verified on board: both LEDs blink at 1 Hz and 2 Hz respectively.**

Smallest example. Use it as the template for a new model (`am13x-model-config`).

- Model: two pulse generators (sample times 1 s and 2 s) feed two C Function blocks that set or clear an LED pin. The C Function headers (Code Generation, Custom Code, Headers) are set in the model; the blocks do not use the GPIO blocks.
- `.syscfg`: module `/drivers/gpio`, instance `GPIO_LEDS`, pins `LED4` (`PA5`) and `LED5` (`PB0`) as outputs.
- Timing: the lowest sample time is multiplied by `MCLK_FREQ_HZ` from SysConfig to get SysTick ticks (`am13x_tick.c` does the conversion). `SysTick_Handler` calls `rt_OneStep()`. The doc text says 200 MHz; the real value comes from the SysConfig clock setup (`sysctl.SYSPLL*` in the `.syscfg`), so read `MCLK_FREQ_HZ` from the generated `ti_sdk_dl_config.h` instead of quoting the doc.
- Config: `ert.tlc`, `AM13E230x`, "Build, load, and run", "Faster Runs".
- Run: connect the LaunchPad by USB and build. Two LEDs blink at 1 Hz and 2 Hz.
- Doc: `doc/html/chapter_6_examples/led_toggle_1Hz.html`.
