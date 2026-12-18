function instances = parsePeripheral(jsonPath, peripheral)
%PARSEPERIPHERAL Return all instances of one peripheral plus derived values.
%
%   instances = am13x.syscfgExport.parsePeripheral(jsonPath, peripheral)
%
%   jsonPath   path returned by am13x.syscfgExport.build
%   peripheral name of the params field, e.g. 'gpioPin', 'adc', 'mcpwm'
%
%   Returns params.<peripheral> from am13x.syscfgExport.readJson as is
%   (struct array, one entry per instance). For peripherals that need extra
%   values the block cannot read from SysConfig directly, those are added as
%   extra fields on every instance:
%     gpioPin  .portDefine .portValue .portBaseDefine .portBaseValue
%              .pinDefine  .pinValue  .iomuxDefine    .iomuxValue
%              .iidxDefine .iidxValue   ([] unless an input pin has its interrupt enabled)
%     uart     .instDefine .instValue  .frequencyDefine .frequencyValue
%              .baudRateDefine .baudRateValue .ibrdDefine .ibrdValue .fbrdDefine .fbrdValue
%              .interruptDefine .interruptValue .interruptHandlerDefine .interruptHandlerValue
%              and for each pin role rx, tx, rts, cts:
%              .<role>PortDefine .<role>PortValue .<role>PinDefine .<role>PinValue
%              .<role>IomuxDefine .<role>IomuxValue .<role>IomuxFuncDefine .<role>IomuxFuncValue
%              Whatever ti_sdk_dl_config.h does not define (unused role, no interrupt,
%              PORT/PIN of rts/cts) is [].
%     uart_hal .instDefine .instValue
%              .hwRegPtrDefine .hwRegPtrValue
%              .parityDefine .parityValue .wordLenDefine .wordLenValue
%              .stopBitDefine .stopBitValue .baudBpsDefine .baudBpsValue
%              .iclkHzDefine .iclkHzValue .divRatioDefine .divRatioValue
%              .rtoTicksDefine .rtoTicksValue .lbkEnDefine .lbkEnValue
%              and for each pin role rx, tx, rts, cts:
%              .<role>IomuxDefine .<role>IomuxValue .<role>IomuxFuncDefine .<role>IomuxFuncValue
%              .<role>IomuxPortDefine .<role>IomuxPortValue .<role>IomuxPinDefine .<role>IomuxPinValue
%              Uses 'uart_hal' as the peripheral key; the JSON module key for
%              /hal_drivers/uart is 'halDriversUart' and is aliased internally.
%     interrupt .interruptDefine .interruptValue .interruptHandlerDefine .interruptHandlerValue
%     adc      .instDefine .baseDefine .resultInstDefine .resultBaseDefine
%     adcSoc   .adcInstDefine .adcBaseDefine .resultInstDefine .resultBaseDefine
%              .channelDefine
%   mcpwm    .instDefine .instValue .baseDefine .baseValue .periodDefine .periodValue
%              .tbphsDefine .tbphsValue and for each compare register
%              pwm1CmpA pwm1CmpB pwm2CmpA pwm2CmpB pwm3CmpA pwm3CmpB cmpC cmpD:
%              .<reg>Define .<reg>Value (initial value from SysConfig)
%              plus .timeBase, .counterCompare and .loadMode (the owned
%              sub-instances; .loadMode is [] if the export has no load mode
%              module). .loadMode.<reg>_loadMode holds the driverlib enum name,
%              e.g. 'DL_MCPWM_COMP_LOAD_FREEZE'.
%   Returns [] if the peripheral is not in the JSON.
%
%  Copyright (C) 2026 Texas Instruments Incorporated
%
%  Redistribution and use in source and binary forms, with or without
%  modification, are permitted provided that the following conditions
%  are met:
%
%    Redistributions of source code must retain the above copyright
%    notice, this list of conditions and the following disclaimer.
%
%    Redistributions in binary form must reproduce the above copyright
%    notice, this list of conditions and the following disclaimer in the
%    documentation and/or other materials provided with the
%    distribution.
%
%    Neither the name of Texas Instruments Incorporated nor the names of
%    its contributors may be used to endorse or promote products derived
%    from this software without specific prior written permission.
%
%  THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS
%  "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT
%  LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR
%  A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT
%  OWNER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL,
%  SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT
%  LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE,
%  DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY
%  THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
%  (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
%  OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

% /hal_drivers/uart produces JSON key 'halDriversUart' (readJson strips leading
% slashes, replaces separators, and camelCases the result). Expose it under the
% caller-friendly key 'uart_hal' so blocks/tests use a consistent name.
jsonPeripheral = peripheral;
if strcmp(peripheral, 'uart_hal')
    jsonPeripheral = 'halDriversUart';
end

params = am13x.syscfgExport.readJson(jsonPath);
if ~isfield(params, jsonPeripheral) || isempty(params.(jsonPeripheral))
    instances = [];
    return;
end
instances = params.(jsonPeripheral);

switch peripheral
    case 'gpioPin'
        instances = addGpioDefines(instances, params);
    case 'uart'
        instances = addUartDefines(instances, params);
    case 'uart_hal'
        instances = addUartHalDefines(instances);
    case 'interrupt'
        instances = addInterruptDefines(instances);
    case 'adc'
        instances = addAdcDefines(instances);
    case 'adcSoc'
        instances = addAdcSocDefines(instances);
    case 'mcpwm'
        instances = addMcpwmDefines(instances, params);
end
end

% =========================================================================
% Peripheral specific additions
% =========================================================================

function gpioPins = addGpioDefines(gpioPins, params)
% Add the C #define names and values of every GPIO pin (see peripheralDefs).

% Like dl_gpio_config.h.xdt: a pin gets the group-wide GROUP_PORT names if its
% group has a fixed port, or if all pins of the group are on the same port.
% Only a group that spans several ports gets GROUP_PIN_PORT names per pin.
groups = instancesOf(params, 'gpio');
pinPortNames = arrayfun(@(pin) devicePinPort(pin.pin.devicePinName), gpioPins, ...
    'UniformOutput', false);

for pinIdx = 1:numel(gpioPins)
    groupName     = gpioPins(pinIdx).ownedBy;
    devicePinName = gpioPins(pinIdx).pin.devicePinName;

    groupPortConfig = 'Any';
    groupIdx = find(strcmp({groups.name}, groupName), 1);
    if ~isempty(groupIdx) && isfield(groups, 'port') && ~isempty(groups(groupIdx).port)
        groupPortConfig = groups(groupIdx).port;
    end
    portsInGroup = unique(pinPortNames(strcmp({gpioPins.ownedBy}, groupName)));
    isGroupPort  = ~strcmp(groupPortConfig, 'Any') || numel(portsInGroup) <= 1;

    hasInterrupt = isequal(gpioPins(pinIdx).interruptEn, true) && ...
        strcmp(gpioPins(pinIdx).direction, 'INPUT');

    defines = am13x.syscfgExport.peripheralDefs('gpio', groupName, ...
        gpioPins(pinIdx).name, devicePinName, isGroupPort, hasInterrupt);
    gpioPins = addDefines(gpioPins, pinIdx, '', defines);
end
end

function uarts = addUartDefines(uarts, params)
% Add the C #define names and values of every UART (see peripheralDefs).
interrupts = instancesOf(params, 'interrupt');

for uartIdx = 1:numel(uarts)
    uart = uarts(uartIdx);

    % Interrupt owned by this UART (only exists if registerInterrupt is set)
    cfg.interrupt = [];
    % (standalone interrupt instances have no ownedBy field)
    if ~isempty(interrupts) && isfield(interrupts, 'ownedBy')
        intIdx = find(strcmp({interrupts.ownedBy}, uart.name), 1);
        if ~isempty(intIdx)
            cfg.interrupt = struct('name', interrupts(intIdx).name, ...
                'handler', interrupts(intIdx).handler, ...
                'source',  interruptSource(interrupts(intIdx)));
        end
    end

    cfg.peripheral  = uart.peripheral;
    cfg.frequencyHz = uart.basicClockSourceCalculatedHidden;
    cfg.baudRate    = uart.targetBaudRate;
    cfg.ibrd        = uart.ibrd;
    cfg.fbrd        = uart.fbrd;
    cfg.direction   = uart.direction;
    cfg.flowControl = uart.flowControl;
    cfg.pins        = uart.pins;

    defines = am13x.syscfgExport.peripheralDefs('uart', uart.name, cfg);
    uarts = addDefines(uarts, uartIdx, '', defines);
end
end

function uarts = addUartHalDefines(uarts)
% Add the C #define names and values of every HAL UART (see peripheralDefs).
% The HAL SysConfig module exposes different fields than /drivers/uart:
%   .BaudRateBps         target baud rate in bps
%   .InputClockHz        UART input clock in Hz
%   .DivideRatio         clock divide ratio enum string
%   .RxInterruptTimeoutTicks  RX timeout ticks
%   .LoopbackEnable      loopback boolean
%   .Parity              parity enum string
%   .WordLength          word-length enum string
%   .StopBits            stop-bits enum string
%   .peripheral          peripheral name (e.g. 'UC4')
%   .direction           direction string (may be missing; assume TX_RX)
%   .flowControl         flow-control string (may be missing; assume NONE)
for uartIdx = 1:numel(uarts)
    uart = uarts(uartIdx);

    cfg.peripheral  = uart.peripheral;
    cfg.baudRate    = uart.BaudRateBps;
    cfg.frequencyHz = uart.InputClockHz;
    cfg.divRatio    = uart.DivideRatio;
    cfg.rtoTicks    = uart.RxInterruptTimeoutTicks;
    cfg.lbkEn       = halBoolStr(uart.LoopbackEnable);
    cfg.parity      = uart.Parity;
    cfg.wordLength  = uart.WordLength;
    cfg.stopBits    = uart.StopBits;

    % direction / flowControl may not appear in the HAL module JSON;
    % default to TX_RX / NONE so the pin-defines logic still works.
    if isfield(uart, 'direction') && ~isempty(uart.direction)
        cfg.direction = uart.direction;
    else
        cfg.direction = 'DL_UART_DIRECTION_TX_RX';
    end
    if isfield(uart, 'flowControl') && ~isempty(uart.flowControl)
        cfg.flowControl = uart.flowControl;
    else
        cfg.flowControl = 'DL_UART_FLOW_CONTROL_NONE';
    end
    cfg.pins = uart.pins;

    defines = am13x.syscfgExport.peripheralDefs('uart_hal', uart.name, cfg);
    uarts = addDefines(uarts, uartIdx, '', defines);
end
end

function boolStr = halBoolStr(val)
% Convert a MATLAB logical or 0/1 from JSON to the C boolean string used in
% ti_sdk_hal_config.h (TRUE / FALSE, uppercase, from Std_Types.h).
if isequal(val, true) || (isnumeric(val) && val ~= 0)
    boolStr = 'TRUE';
else
    boolStr = 'FALSE';
end
end

function interrupts = addInterruptDefines(interrupts)
% Add the C #define names and values of every interrupt (see peripheralDefs).
for intIdx = 1:numel(interrupts)
    defines = am13x.syscfgExport.peripheralDefs('interrupt', interrupts(intIdx).name, ...
        interrupts(intIdx).handler, interruptSource(interrupts(intIdx)));
    interrupts = addDefines(interrupts, intIdx, '', defines);
end
end

function adcs = addAdcDefines(adcs)
% Add the C #define names and values of every ADC instance (see peripheralDefs).
for adcIdx = 1:numel(adcs)
    defines = am13x.syscfgExport.peripheralDefs('adc', adcs(adcIdx).name);
    adcs = addDefines(adcs, adcIdx, '', defines);
end
end

function socs = addAdcSocDefines(socs)
% Add the C #define names and values of every ADC SOC sub-instance (see peripheralDefs).
for socIdx = 1:numel(socs)
    defines = am13x.syscfgExport.peripheralDefs('adc_soc', socs(socIdx).name);
    socs = addDefines(socs, socIdx, '', defines);
end
end

function pwms = addMcpwmDefines(pwms, params)
% Add the C #define names and values of every MCPWM instance (see peripheralDefs).
% The period, phase shift and compare values live in the time base and counter
% compare sub-instances, which point back to the MCPWM instance with .ownedBy.
timeBases = instancesOf(params, 'mcpwmTimeBase');
compares  = instancesOf(params, 'mcpwmCounterCompare');
loadModes = instancesOf(params, 'mcpwmLoadMode');

for pwmIdx = 1:numel(pwms)
    name = pwms(pwmIdx).name;
    tb   = timeBases(find(strcmp({timeBases.ownedBy}, name), 1));
    cc   = compares(find(strcmp({compares.ownedBy}, name), 1));
    if isempty(tb) || isempty(cc)
        error('am13x:syscfgExport:parsePeripheral:McpwmIncomplete', ...
            'MCPWM instance ''%s'' has no time base or counter compare in the SysConfig export.', name);
    end
    lm = loadModes(find(strcmp({loadModes.ownedBy}, name), 1));
    if isempty(lm), lm = []; end

    cfg.peripheral = pwms(pwmIdx).selectedInstance;
    cfg.period     = tb.periodValue;
    cfg.phaseShift = tb.phaseShiftValue;
    cfg.compare    = cc;

    defines = am13x.syscfgExport.peripheralDefs('mcpwm', name, cfg);
    pwms = addDefines(pwms, pwmIdx, '', defines);
    pwms(pwmIdx).timeBase       = tb;
    pwms(pwmIdx).counterCompare = cc;
    pwms(pwmIdx).loadMode       = lm;
end
end

% =========================================================================
% Local helpers
% =========================================================================

function instances = addDefines(instances, idx, prefix, defines)
% Copy a peripheralDefs result into the fields of instances(idx), flattening nested structs:
%   .port -> .<prefix>PortDefine, .portValue -> .<prefix>PortValue
% so that a UART pin role rx with .port gives .rxPortDefine / .rxPortValue.
% Fields are set on the array (not on a copy of the element) so new fields are
% added to every instance. Each ...Define is followed by its ...Value.
names = fieldnames(defines);
for nameIdx = 1:numel(names)
    name  = names{nameIdx};
    value = defines.(name);
    key   = name;
    if ~isempty(prefix), key = [prefix upper(name(1)) name(2:end)]; end

    if isstruct(value)
        instances = addDefines(instances, idx, key, value);
    elseif endsWith(name, 'Value') && isfield(defines, name(1:end-5))
        continue;   % set together with its name below
    else
        instances(idx).([key 'Define']) = value;
        if isfield(defines, [name 'Value'])
            instances(idx).([key 'Value']) = defines.([name 'Value']);
        end
    end
end
end

function source = interruptSource(interrupt)
% Interrupt source name as SysConfig uses it for the IRQ (e.g. 'UC1_INT').
if isequal(interrupt.pinmuxPeripheral, true)
    source = interrupt.intSourcePinmuxPeripheral;
else
    source = interrupt.intSource;
end
end

function instances = instancesOf(params, peripheral)
% Instances of a peripheral in params, or an empty struct (with .name/.ownedBy) if none.
if isfield(params, peripheral) && ~isempty(params.(peripheral))
    instances = params.(peripheral);
else
    instances = struct('name', {}, 'ownedBy', {});
end
end

function portName = devicePinPort(devicePinName)
% 'PA5' -> 'A' (port letter), '' if the name is not of the form P<letter><number>.
tok = regexp(devicePinName, '^P([A-Z])\d+$', 'tokens', 'once');
if isempty(tok), portName = ''; else, portName = tok{1}; end
end
