# adc

Block: `ADC Read AM13x` (`NumSocs`, `SampleTime`: `.agents/skills/am13x-peripheral-blocks/SKILL.md`).

| Example | `.syscfg` facts |
|---|---|
| `adc_uart_print_am13e230x` | ADC instance `APP_ADC_0`, `SOC0.channel = "PA16"`; UART `APP_UART_0` on `UC4`, TX `PA0` |
| `adc_16soc_uart_am13e230x` | `APP_ADC_0` with 16 SOCs (all set to channel `PA16`); UART `APP_UART_0` |
| `adc_led_threshold_am13e230x` | `APP_ADC_0`, `SOC0.channel = "PA16"`; GPIO `GPIO_LEDS` (pin `LED4` on `PA5`) |
| `adc_uart_print_am13e232x` | AM13E232x LaunchPad copy of `adc_uart_print_am13e230x`: `APP_ADC_0`, `SOC0.channel = "PA27"` (the pin the SDK 232x LaunchPad ADC examples use); UART `APP_UART_0` on `UC4`, TX `PA0` |

- `NumSocs` may be lower than the SOCs configured in SysConfig; the build errors if it is higher.
- Software trigger: positive `SampleTime`. Hardware-trigger mode: `-1` and a subsystem called from an interrupt (see `examples/pwm/AGENTS.md`, `pwm_adcsoc`).
- Output is uint16 per SOC.
- `adc_uart_print_am13e232x` check from the PC: open the XDS110 application UART at 115200 8N1. One 4-digit line prints every 0.1 s. Jumper `PA27` to GND: `0000`. Jumper `PA27` to 3.3 V: about `4095`. Check the LaunchPad pinout for the header position of `PA27`.
- Doc: `doc/html/chapter_6_examples/adc.html`.
