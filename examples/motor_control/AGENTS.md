# motor_control

Sensorless field-oriented control (FOC) for a Teknic M-2310P motor with a DRV8323RS gate driver on the AM13E230x LaunchPad. Needs Motor Control Blockset.

| File | Role |
|---|---|
| `foc_sensorless_am13e230x.slx` | Main model. A variant subsystem keeps the plant (motor, inverter) in simulation only and the algorithm in generated code. The current loop reads the phase currents with two `ADC Read AM13x` blocks (`ADC_2` for Iu, `ADC_1` for Iv) and writes the six compares with one `PWM AM13x` block (`MTR1_MCPWM_BASE`). Logging and receiving go through the `UART HAL Write AM13x` and `UART HAL Read AM13x` blocks, with 0x5353 / 0x4545 framing at 5 Mbaud, so `foc_host_serial_logger.slx` works with it. RX is polled every 1 ms (`Function-Call Generator`) and `UART HAL Read` is in `Fixed-size packets` mode (uint16, length 2), so it returns the 4-byte speed reference packets directly; TX sends the uint16 word straight into `UART HAL Write` (no Split Word). The ADC power-up and TBCLK enable stay in the `Initialize Driver and PWM Clock` C Function, so `PWM AM13x` has `StartPwm` off |
| `foc_sensorless_am13e230x.syscfg` | Three ADC instances `ADC_0`, `ADC_1`, `ADC_2` (triggered by `DL_ADC_TRIGGER_PWM4_SOCA`, the SDK 26.02 name of the old `MCPWM4_SOCA`; without it SysConfig falls back to a software trigger and the current loop never runs; channels `PA17`, `PA27`, `PA30`, SOCs named `MTR1_IW_SEN`, `MTR1_IV_SEN`, `MTR1_IU_SEN`); MCPWM instance `MTR1_MCPWM_BASE` on `MCPWM4`; HAL UART `APP_UART_HAL_0` (UC4, PA0 TX / PA1 RX, 5 Mbaud, Rx Interrupt Timeout Ticks 8); interrupt `MTR1_FOC_INT1`; GPIO `MTR1_GATE_DRIVER` with `GATE_EN_GPIO`, `GATE_MODE_GPIO`, `GATE_GAIN_GPIO`, `GATE_CAL_GPIO` |
| `foc_sensorless_am13e230x_data.m` | Motor and control parameters. Run it before simulating or building |
| `foc_sensorless_api_caller_am13e230x.slx` | Earlier version of the main model that uses C Function blocks (`ADC API Caller`, `MCPWM API Caller`) for the ADC and PWM and calls into `src/am13x_serial_util.c` for the serial link, instead of the AM13x blocks |
| `foc_sensorless_api_caller_am13e230x.syscfg` | SysConfig of the API caller model: the three ADCs (triggered by `DL_ADC_TRIGGER_MCPWM4_SOCA`) and the MCPWM, no HAL UART (the serial link is plain driverlib) |
| `foc_sensorless_api_caller_am13e230x_data.m` | Parameters of the API caller model |
| `linker_m33_ti_arm_clang.cmd` | Custom linker command file |
| `foc_host_serial_logger.slx` | Host-side model for runtime monitoring over serial. Not a build target — it is a PC-side utility, so it is deliberately absent from `test/examples/examples_config.json` and is not built by `build_example_am13x`. Open it in MATLAB on the host to monitor the target's serial output. |

- Current loop runs at the PWM frequency (20 kHz nominal); a speed loop sits outside it (`doc/html/chapter_6_examples/motor_control.html`).
- Do not change the ADC trigger or MCPWM settings in SysConfig without re-tuning; the current sampling is tied to PWM4 SOCA.
- The main model uses the LaunchPad debug COM port (UC4) for its serial link, so it cannot be combined with PIL or External mode.
