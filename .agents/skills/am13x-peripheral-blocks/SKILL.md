---
name: am13x-peripheral-blocks
description: Use the AM13x peripheral blocks (GPIO In/Out, ADC Read, PWM, UART DL and HAL Read/Write) in a Simulink model, with their parameters, ports and the SysConfig instance each needs. Use when adding or fixing a GPIO, ADC, PWM or UART block, or when asked which block reads a pin or writes serial data.
---

# AM13x peripheral blocks

## When to use

Placing or parameterizing a block from library `peripheral_library_blocks_am13x`. The block table with source files is in `blocks/AGENTS.md`.

## Workflow

1. Link a `.syscfg` that already configures the peripheral (`am13x-syscfg`). Blocks only read it; they do not create peripherals.
2. Add the block: `add_block('peripheral_library_blocks_am13x/<Block name>', [model '/name'])`. Load the library first with `load_system('peripheral_library_blocks_am13x')`.
3. Set `Instance` (or `Pin` for GPIO) to a `$name` from the `.syscfg`. It is plain text; in the dialog the Select... button lists the names found in the `.syscfg` (it runs `am13x.syscfgExport.build` itself when the model's `<syscfg>_syscfg_out/syscfg_all_params.json` is missing or older than the `.syscfg`). From a script, list the valid names with `am13x.blocks.adc.getInstanceNames(model)`, `am13x.blocks.pwm.getInstanceNames(model)`, `am13x.blocks.uart.getInstanceNames(model, direction)`, `am13x.blocks.uart.getHalInstanceNames(model, direction)` or `am13x.blocks.gpio.getInstanceNames(model, direction)` (`direction` is `'TX'` or `'RX'` for UART, `'OUTPUT'` or `'INPUT'` for GPIO).
4. Set the other parameters (below) with `set_param(block, 'Name', 'value')`. Parameters are properties of the block's System object class; checkboxes take `'on'` / `'off'`.
5. Build. The build reports mismatches with the `.syscfg` as errors (`am13x.blocks.adc.checkModel`, `am13x.blocks.pwm.checkModel`, `getInstance`); editing a parameter does not check the `.syscfg`.

## Blocks

| Block | Parameters | Ports |
|---|---|---|
| `GPIO Out AM13x` | `Pin`, `Invert` (checkbox, default off) | input only |
| `GPIO In AM13x` | `Pin`, `OutputDataType` (`boolean` default, ...), `SampleTime` | one output |
| `ADC Read AM13x` | `Instance`, `NumSocs` (popup, 1 to 16), `SampleTime` (default `-1`) | `NumSocs` uint16 outputs, SOC0 to SOC`N-1` |
| `PWM AM13x` | `Instance`, six compare checkboxes, `PeriodPort`, `Units` (`Counts` or `Duty`), `StartPwm` (default on) | one input per ticked compare, plus one for period (max 7) |
| `UART Write AM13x` | `Instance` | input uint8 vector, or any real numeric type (uint16, int16, uint32, int32, single, double, logical; each element is sent as its bytes, low byte first), output uint32 bytes accepted |
| `UART Read AM13x` | `Instance`, `MaxBytes` (1 to 256, default 1), `SampleTime`, `Framing` (`Raw bytes` default, or `Fixed-size packets`), `DataType` (default uint16), `PacketLength` (1 to 64), `TimeoutPolls` (default 3) | outputs: data (uint8, `MaxBytes`; in packet mode `PacketLength` elements of `DataType`, the last complete packet), count (uint32; in packet mode packets completed this step), error (uint8 mask: 1 overrun, 2 break, 4 parity, 8 framing) |
| `UART HAL Write AM13x`, `UART HAL Read AM13x` | same as the DL blocks | same |

Notes that the code does not state in one place:

- UART HAL Write sends what fits in the TX FIFO (it finishes an element it has started, so a word is never cut in two); UART DL Write waits for room and sends everything. Read returns what is in the RX FIFO. In `Fixed-size packets` mode Read keeps a partial packet between steps and drops it after `TimeoutPolls` steps without a byte, so no Packet Assembler or Split Word is needed. Baud rate and pins are set in SysConfig, not in the block.
- The HAL blocks call the SDK UART HAL API (`Uart_Hal_TxPolling`/`TxContinuePolling`/`TxAbort` for Write, `GetRxStatus`/`RxPolling`/`RxContinuePolling`/`RxAbort` for Read) through `include/am13x_uart_hal.h`; the DL blocks call `DL_UART_*`. Each step ends its HAL transfer with the abort call, because the HAL keeps the buffer pointer. Read error bits: 1 overrun, 2 break, 4 parity, 8 framing, 16 noise.
- DL blocks (`UART Write/Read AM13x`) use instances from `/drivers/uart`; HAL blocks use `/hal_drivers/uart`. Example names: `APP_UART_0`, `APP_UART_HAL_0`.
- ADC `SampleTime` `-1` means hardware-trigger mode: the sequencer is not forced; place the block in a subsystem called by an interrupt. A positive value is a software-triggered step time in seconds. Example trigger: `pwm_adcsoc` links the ADC sequencer to PWM4 SOCA in SysConfig.
- PWM compare names, in checkbox and port order: `PWM1_CMPA`, `PWM1_CMPB`, `PWM2_CMPA`, `PWM2_CMPB`, `PWM3_CMPA`, `PWM3_CMPB` (`am13x.blocks.pwm.compareNames()`). Property names for one compare: `am13x.blocks.pwm.compareParam('PWM2_CMPA')` returns `Cmp2A`. CMPC and CMPD are not supported yet.
- PWM has no load-mode parameter. The block reads each register's shadow to active load mode from SysConfig (`am13x.blocks.pwm.useActiveWrite`): Freeze calls `DL_MCPWM_setCounterCompareActiveValue` (takes effect at once, so the output can change mid-period), zero / period / zero and period call `DL_MCPWM_setCounterCompareShadowValue`. The Period input follows the same rule (`period_loadMode` `SHADOW_LOAD_DISABLE` writes the active period).
- The ports follow `NumSocs` and the PWM checkboxes by themselves (no callback, no Inport/Outport blocks). After `set_param` on one of them, lines to ports that no longer exist are dropped, so reconnect.
- Keep blocks linked to the library. A linked block follows the class; an unlinked copy does not.

## When NOT to use

Interrupt-driven timing (`blocks/hwi_am13x.tlc`, Hardware Interrupt block): see `doc/html/chapter_7_blocks/blocks_am13x.html`; not covered by this skill.

## Guardrails

- A `Pin` or `Instance` that is not in the `.syscfg` is the most common failure. Fix the `.syscfg` link first.
- Do not invent block names. The names above are exactly the strings in `blocks/block_*/build*LibraryBlocks.m`.
