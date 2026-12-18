# uart

Blocks: `UART Write AM13x`, `UART Read AM13x` (DL driver), `UART HAL Write AM13x`, `UART HAL Read AM13x` (HAL). Details and the non-blocking behavior: `.agents/skills/am13x-peripheral-blocks/SKILL.md`.

| Example | `.syscfg` facts |
|---|---|
| `uart_echo_am13e230x` | `/drivers/uart`, instance `APP_UART_0`, `UC4`, RX `PA1`, TX `PA0`, `targetBaudRate = 115200` |
| `uart_hal_echo_am13e230x` | `/hal_drivers/uart`, instance `APP_UART_HAL_0`, `UC4`, RX `PA1`, TX `PA0` |
| `uart_rx_led_am13e230x` | `APP_UART_0` (RX `PA1`) plus GPIO `GPIO_LEDS` (`LED4` on `PA5`, `LED5` on `PB0`) |
| `gpio_to_uart_am13e230x` | GPIO `GPIO_INPUTS` (pin `BUTTON` on `PA16`, `PULL_UP`) plus `APP_UART_0` (TX `PA0`) |
| `uart_echo_am13e232x` | AM13E232x LaunchPad copy of `uart_echo_am13e230x`: same blocks and pins (`UC4`, RX `PA1`, TX `PA0`, 115200), device `AM13E232N9` / `LQFP128` |

- `uart_echo_am13e232x` check from the PC (no wiring): open the XDS110 application UART at 115200 8N1 with local echo off and send text. The board returns every byte. **Verified on board: 200/200 bytes echoed when paced at ~4 ms per byte.** (Note: model polls RX every 1 ms, so burst input >4 ms/byte overflows the FIFO; human typing is fine. Same behavior on 230x.)
- Baud rate and pins live in SysConfig, not in the block. The same UART `UC4` is used by every example, so do not enable a second block on a different instance without checking pin conflicts.
- Use DL blocks with `/drivers/uart` instances and HAL blocks with `/hal_drivers/uart` instances; they are not interchangeable.
- Doc: `doc/html/chapter_6_examples/uart.html`.
