# blocks/

Source of the library `peripheral_library_blocks_am13x` (one folder per peripheral). Each `build*LibraryBlocks.m` stamps blocks into the library; it is a developer tool, not something a customer runs. Customers place the blocks from the library. Usage: `.agents/skills/am13x-peripheral-blocks/SKILL.md`.

| Block | Builder | System object |
|---|---|---|
| `ADC Read AM13x` | `block_ADC/buildAdcLibraryBlocks.m` | `block_ADC/am13xAdcRead.m` |
| `GPIO Out AM13x`, `GPIO In AM13x` | `block_GPIO/buildGpioLibraryBlocks.m` | `block_GPIO/am13xDigitalOut.m`, `am13xDigitalIn.m` |
| `PWM AM13x` | `block_PWM/buildPwmLibraryBlocks.m` | `block_PWM/am13xPwm.m` |
| `UART Write AM13x`, `UART Read AM13x` | `block_UART/buildUartLibraryBlocks.m` | `block_UART/am13xUartDLWrite.m`, `am13xUartDLRead.m` |
| `UART HAL Write AM13x`, `UART HAL Read AM13x` | `block_UART/buildUartLibraryBlocks.m` | `block_UART/am13xUartHALWrite.m`, `am13xUartHALRead.m` |

Hardware Interrupt block: `hwi_am13x.c`, `hwi_am13x.tlc`, `hwi_am13x.mexw64` (see `genMexForHWI.m`).

## Pattern (all blocks)

- Each library block is a bare MATLAB System block (no mask, no subsystem) whose `System` is the class in the table. The class is the block: each public property is one dialog field, `getNumInputsImpl` / `getNumOutputsImpl` with `getInputNamesImpl` / `getOutputNamesImpl` give the ports (ADC follows `NumSocs`, PWM follows the compare and period checkboxes), and `getIconImpl` draws the icon. There is no `Config` string and no port callback.
- Every block has a `Select...` button next to `Instance` / `Pin`. It sits right below that field and lists only the instances found in the model's SysConfig JSON (for the right direction: GPIO output or input, UART TX or RX) and sets the property. If the JSON does not exist yet or is older than the `.syscfg`, the button runs `am13x.syscfgExport.build` first (needs `SYSCFG_ROOT`). A class adds it with `getPropertyGroupsImpl` calling `am13x.blocks.getSelectGroup(mfilename('class'), <property>, @(b) <list function>, <label>)`; the button runs `am13x.blocks.selectInstance` on `actionData.SystemHandle`. Keep it on every new peripheral block. `test/blocks/testPeripheralBlocks.m` checks that the button exists and that its list holds the block's instance.
- `Instance` and `Pin` are plain text. They are checked against the model's `.syscfg` at build time (`am13x.blocks.<peripheral>.getInstance` and `checkModel`). To list valid names: `am13x.blocks.<peripheral>.getInstanceNames` (see its help for the arguments).
- The block reads names and macros from `<syscfg>_syscfg_out/syscfg_all_params.json`. The block package code is in `+am13x/+blocks/+<peripheral>/`.
- The dialog prompt of a property is the first line of its comment. Make it a short full label ("Number of SOCs to read (1 to 16)."), and put detail on the following lines. A first line that is a cut-off sentence, or a name that repeats the property, shows up as a broken prompt. `test/blocks/testPeripheralBlocks.m` checks this.
- ADC and PWM ports carry the pin from SysConfig (`SOC0/Ch15/PA16`, `PWM1_CMPA/PA11`) through `am13x.blocks.adc.getSocLabels` and `am13x.blocks.pwm.getPortLabels`, called from `getOutputNamesImpl` / `getInputNamesImpl`. They never throw and fall back to the plain names when the model has no SysConfig JSON.
- The builder only registers the System block in the library. Adding a parameter is one property with a default in the class; the builder and the library are not touched. Do not edit `library/am13x/` by hand. The library is saved in R2024b format.
- After a class change, MATLAB keeps the old class cached. Run `bdclose all`, rerun the builder twice, then check that the library loads with no warning (`lastwarn`).

## Changing a block without breaking existing models

Models and shipped examples store the property values by name. When a property is missing from the class, MATLAB loads the model with only a warning ("cannot restore the following parameters") and drops the value.

- Add a property: give it a default that reproduces the old behaviour.
- Never rename, remove or retype a property. If a rename is needed, keep the old property and map it in the class.
- Keep the number and order of ports for the same property values.
- Blocks in a model must stay linked to the library. An unlinked copy keeps its own settings and does not follow the class.
- After a change, open and build every model in `examples/` (`test/examples/build_all_am13x_core.m`).
