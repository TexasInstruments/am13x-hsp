# external_mode

Model: `external_mode_serial_am13e230x.slx`, linked to `external_mode_serial_am13e230x.syscfg`. SOM boards: use `external_mode_serial_am13e230x_SOM.syscfg`; the board name in the model is the same.

- Monitor and Tune over serial with "XCP on Serial" (`ExtModeMexFile=ext_xcp`). Target XCP files: `rtiostream_serial_am13x.c`, `xcp_platform_custom.c` (`registry/attributes/XCPonSerial_ExternalModeBuildConfig.xml`).
- `.syscfg`: `/drivers/gpio`, instance `GPIO_GRP_0`, and `/hal_drivers/uart`, instance `APP_UART_HAL_0` (UC4, PA0 TX, PA1 RX, 115200 baud, Rx Interrupt Timeout Ticks 8). `src/rtiostream_serial_am13x.c` has no UART settings of its own; it uses this instance (`am13x.internal.configureHostLinkUart`). Change pins or baud in SysConfig. The timeout ticks must be 1 to 15; the SysConfig default 16 turns the timeout off and the link stalls (the build errors).
- Config: BuildAction "Build", BuildConfiguration "Debug".
- Run: set the COM port (`Connection.Serialport`; the baud rate comes from the SysConfig UART at build time), click Monitor and Tune. Steps and limits: `.agents/skills/am13x-verify/SKILL.md`.
- Doc: `doc/html/chapter_6_examples/external_mode.html`.
