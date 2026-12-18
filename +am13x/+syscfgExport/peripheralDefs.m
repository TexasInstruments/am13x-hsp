function defs = peripheralDefs(peripheral, varargin)
%PERIPHERALDEFS Build C #define names and values for any peripheral.
%
%   All define name patterns and value formats are centralized here.
%   Callers get a struct of strings; no string formatting elsewhere.
%
%   GPIO:
%     defs = am13x.syscfgExport.peripheralDefs('gpio', group, pinName)
%     defs = am13x.syscfgExport.peripheralDefs('gpio', group, pinName, devicePinName)
%     defs = am13x.syscfgExport.peripheralDefs('gpio', group, pinName, devicePinName, ...
%                                              isGroupPort, hasInterrupt)
%     isGroupPort   true if the SDK names PORT/PORT_BASE after the group only
%                   (GROUP_PORT) instead of per pin (GROUP_PIN_PORT). Default false.
%     hasInterrupt  true for an input pin with its interrupt enabled (adds IIDX).
%     Returns: .port .portValue .portBase .portBaseValue .pin .pinValue .iomux
%              .iomuxValue .iidx .iidxValue   (iidx fields are [] without interrupt)
%
%   UART (driverlib):
%     defs = am13x.syscfgExport.peripheralDefs('uart', instName, cfg)
%     cfg   struct of the SysConfig values the defines are built from:
%           .peripheral .frequencyHz .baudRate .ibrd .fbrd .direction .flowControl
%           .pins (struct with rxPin/txPin/rtsPin/ctsPin solutions) and
%           .interrupt ([] or struct with .name .handler .source)
%     Returns: .inst .frequency .baudRate .ibrd .fbrd (each with a ...Value),
%              .interrupt .interruptHandler (each with a ...Value) and the pin
%              roles .rx .tx .rts .cts, each with .port .pin .iomux .iomuxFunc
%              (and ...Value). Everything the header does not define is [].
%
%   UART HAL:
%     defs = am13x.syscfgExport.peripheralDefs('uart_hal', instName, cfg)
%     cfg   struct of the SysConfig values the defines are built from:
%           .peripheral .frequencyHz .baudRate .divRatio .rtoTicks .lbkEn
%           .parity .wordLength .stopBits .direction .flowControl
%           .pins (struct with rxPin/txPin/rtsPin/ctsPin solutions)
%     Returns: .hwRegPtr .inst .baudBps .iclkHz .divRatio .rtoTicks .lbkEn
%              .parity .wordLen .stopBit (each with a ...Value) and the pin
%              roles .rx .tx .rts .cts, each with .port .pin .iomux .iomuxFunc
%              (and ...Value) using the IOMUX_<role> naming from ti_sdk_hal_config.h.
%              No IBRD/FBRD and no interrupt defines (HAL handles these internally).
%
%   INTERRUPT:
%     defs = am13x.syscfgExport.peripheralDefs('interrupt', name, handler, source)
%     Returns: .interrupt .interruptValue .interruptHandler .interruptHandlerValue
%
%   SPI:
%     defs = am13x.syscfgExport.peripheralDefs('spi', instName)
%
%   TIMER:
%     defs = am13x.syscfgExport.peripheralDefs('timer', instName)
%
%   ADC:
%     defs = am13x.syscfgExport.peripheralDefs('adc', instName)
%
%   ADC_SOC:
%     defs = am13x.syscfgExport.peripheralDefs('adc_soc', socName)
%
%   MCPWM:
%     defs = am13x.syscfgExport.peripheralDefs('mcpwm', instName, cfg)
%     cfg   struct of the SysConfig values the defines are built from:
%           .peripheral (e.g. 'MCPWM4')  .period  .phaseShift
%           .compare    (struct with the PWM1_CMPA ... CMPD initial values)
%     Returns: .inst .base .period .tbphs .pwm1CmpA .pwm1CmpB .pwm2CmpA
%              .pwm2CmpB .pwm3CmpA .pwm3CmpB .cmpC .cmpD (each with a ...Value)
%              as in dl_mcpwm_config.h.xdt. ..._INST is the peripheral itself
%              (MCPWM4), ..._BASE its base address macro.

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

switch lower(peripheral)
    case 'gpio',      defs = gpioDefines(varargin{:});
    case 'uart',      defs = uartDefines(varargin{:});
    case 'uart_hal',  defs = uartHalDefines(varargin{:});
    case 'interrupt', defs = interruptDefines(varargin{:});
    case 'spi',       defs = spiDefines(varargin{:});
    case 'timer',     defs = timerDefines(varargin{:});
    case 'adc',       defs = adcDefines(varargin{:});
    case 'adc_soc',   defs = adcSocDefines(varargin{:});
    case 'mcpwm',     defs = mcpwmDefines(varargin{:});
    otherwise
        error('am13x:syscfgExport:peripheralDefs:UnknownPeripheral', ...
            'Unknown peripheral ''%s''. Supported: gpio, uart, uart_hal, interrupt, spi, timer, adc, adc_soc, mcpwm.', ...
            peripheral);
end
end

% =========================================================================
% GPIO
% =========================================================================

function n = gpioDefines(group, pinName, devicePinName, isGroupPort, hasInterrupt)
% Define names follow the SDK XDT pattern (dl_gpio_config.h.xdt). The pin name is
% used as written in SysConfig (not upper-cased), like the XDT does:
%   GROUP_PORT / GROUP_PORT_BASE        when the whole group is on one port
%   GROUP_PINNAME_PORT / _PORT_BASE     when the group spans several ports
%   GROUP_PINNAME_PIN / _IOMUX          always
%   GROUP_PINNAME_IIDX                  input pins with the interrupt enabled
% Values are derived from devicePinName (e.g. 'PA5', 'PB0').
if nargin < 3, devicePinName = ''; end
if nargin < 4, isGroupPort = false; end
if nargin < 5, hasInterrupt = false; end
% Define names (used as C macro identifiers)
if isGroupPort
    n.port     = [group '_PORT'];
    n.portBase = [group '_PORT_BASE'];
else
    n.port     = [group '_' pinName '_PORT'];
    n.portBase = [group '_' pinName '_PORT_BASE'];
end
n.pin       = [group '_' pinName '_PIN'];
n.iomux     = [group '_' pinName '_IOMUX'];
% Define values (computed from device pin name)
[n.portValue, n.portBaseValue, n.pinValue, n.iomuxValue, n.iidxValue] = ...
    gpioValues(devicePinName);
if hasInterrupt
    n.iidx = [group '_' pinName '_IIDX'];
else
    n.iidx = [];
    n.iidxValue = [];
end
end

function [portVal, portBaseVal, pinVal, iomuxVal, iidxVal] = gpioValues(devicePinName)
% Derive PORT, PORT_BASE, PIN, IOMUX, IIDX values from device pin name (e.g. 'PA5').
%   PORT:      port letter index A=0, B=1, ... -> (GPIO{N})
%   PORT_BASE: same port, base address suffix  -> (GPIO{N}_BASE)
%   PIN:       numeric suffix                  -> (DL_GPIO_PIN({N}))
%   IOMUX:     always                          -> (IOMUX_PINCM_{devicePinName})
%   IIDX:      interrupt index of the pin      -> (DL_GPIO_IIDX_DIO{N})
[portNum, pinNum] = parseDevicePin(devicePinName);
if isempty(portNum)
    portVal = '<?>'; portBaseVal = '<?>'; pinVal = '<?>'; iomuxVal = '<?>'; iidxVal = '<?>';
    return;
end
portVal      = sprintf('(GPIO%d)', portNum);
portBaseVal  = sprintf('(GPIO%d_BASE)', portNum);
pinVal       = sprintf('(DL_GPIO_PIN(%d))', pinNum);
iomuxVal     = sprintf('(IOMUX_PINCM_%s)', devicePinName);
iidxVal      = sprintf('(DL_GPIO_IIDX_DIO%d)', pinNum);
end

function [portNum, pinNum] = parseDevicePin(devicePinName)
% Device pin name (e.g. 'PA5') -> port index (A=0, B=1, ...) and pin number.
% Both are [] if the name is empty or not of the form P<letter><number>.
portNum = []; pinNum = [];
if isempty(devicePinName), return; end
tok = regexp(devicePinName, '^P([A-Z])(\d+)$', 'tokens', 'once');
if isempty(tok), return; end
portNum = double(tok{1}) - double('A');
pinNum  = str2double(tok{2});
end

% =========================================================================
% UART
% =========================================================================

function n = uartDefines(instName, cfg)
% Define names and values follow dl_uart_config.h.xdt and dl_interrupt_config.h.xdt.
%   INST / INST_FREQUENCY   UC<n>_INST_PTR / clock of the UART in Hz
%   GPIO_<inst>_RX_PORT     GPIO<n>            (TX the same)
%   GPIO_<inst>_RX_PIN      DL_GPIO_PIN_<n>    (TX the same)
%   GPIO_<inst>_IOMUX_RX    (IOMUX_PINCM_<pad>)         (TX, RTS, CTS the same)
%   GPIO_<inst>_IOMUX_RX_FUNC  IOMUX_<pad>_<signal>     (TX, RTS, CTS the same)
%   BAUD_RATE / IBRD_<freq>_<baud>_BAUD / FBRD_<freq>_<baud>_BAUD
% RX/TX are only defined for the directions in use, RTS/CTS only with flow control.
n.inst           = [instName '_INST'];
n.instValue      = [cfg.peripheral '_INST_PTR'];
n.frequency      = [instName '_INST_FREQUENCY'];
n.frequencyValue = sprintf('%d', cfg.frequencyHz);
n.baudRate       = [instName '_BAUD_RATE'];
n.baudRateValue  = sprintf('(%d)', cfg.baudRate);

% The IBRD/FBRD names carry the clock and baud rate, e.g. _IBRD_125_MHZ_115200_BAUD.
baudTag = sprintf('%s_%d_BAUD', frequencyTag(cfg.frequencyHz), cfg.baudRate);
n.ibrd      = [instName '_IBRD_' baudTag];
n.ibrdValue = sprintf('(%d)', cfg.ibrd);
n.fbrd      = [instName '_FBRD_' baudTag];
n.fbrdValue = sprintf('(%d)', cfg.fbrd);

% Interrupt of this UART, from the owned /drivers/interrupt instance (if any).
if isempty(cfg.interrupt)
    irq = interruptDefines([], [], []);
else
    irq = interruptDefines(cfg.interrupt.name, cfg.interrupt.handler, cfg.interrupt.source);
end
n.interrupt             = irq.interrupt;
n.interruptValue        = irq.interruptValue;
n.interruptHandler      = irq.interruptHandler;
n.interruptHandlerValue = irq.interruptHandlerValue;

useRx  = ~strcmp(cfg.direction, 'DL_UART_DIRECTION_TX');
useTx  = ~strcmp(cfg.direction, 'DL_UART_DIRECTION_RX');
useRts = any(strcmp(cfg.flowControl, {'DL_UART_FLOW_CONTROL_RTS', 'DL_UART_FLOW_CONTROL_RTS_CTS'}));
useCts = any(strcmp(cfg.flowControl, {'DL_UART_FLOW_CONTROL_CTS', 'DL_UART_FLOW_CONTROL_RTS_CTS'}));
n.rx  = uartPinDefines(instName, 'RX',  useRx,  true,  cfg.pins, 'rxPin');
n.tx  = uartPinDefines(instName, 'TX',  useTx,  true,  cfg.pins, 'txPin');
n.rts = uartPinDefines(instName, 'RTS', useRts, false, cfg.pins, 'rtsPin');
n.cts = uartPinDefines(instName, 'CTS', useCts, false, cfg.pins, 'ctsPin');
end

function t = uartPinDefines(instName, role, isUsed, hasPortAndPin, pins, pinKey)
% PORT/PIN/IOMUX/IOMUX_FUNC names and values for one UART pin role. Every
% field is [] if the header does not define the role (unused, or no PORT/PIN).
t = gpioPinGroup(instName, role);
t.portValue = []; t.pinValue = []; t.iomuxValue = []; t.iomuxFuncValue = [];
if ~isUsed || ~isfield(pins, pinKey)
    t.port = []; t.pin = []; t.iomux = []; t.iomuxFunc = [];
    return;
end
pad = pins.(pinKey).devicePinName;            % e.g. 'PA9'
[portNum, pinNum] = parseDevicePin(pad);
if isempty(portNum)
    unknown = '<?>';
    portValue = unknown; pinValue = unknown; iomuxValue = unknown; iomuxFuncValue = unknown;
else
    portValue      = sprintf('GPIO%d', portNum);
    pinValue       = sprintf('DL_GPIO_PIN_%d', pinNum);
    iomuxValue     = sprintf('(IOMUX_PINCM_%s)', pad);
    iomuxFuncValue = sprintf('IOMUX_%s_%s', pad, pins.(pinKey).peripheralPinName);
end
t.iomuxValue     = iomuxValue;
t.iomuxFuncValue = iomuxFuncValue;
if hasPortAndPin
    t.portValue = portValue;
    t.pinValue  = pinValue;
else
    t.port = []; t.pin = [];
end
end

function tag = frequencyTag(frequencyHz)
% Clock frequency as written in the IBRD/FBRD names: 125000000 -> '125_MHZ'.
% Same scaling and rounding (whole units) as getUnitPrefix in the SDK common.syscfg.js.
if frequencyHz * 1e-9 >= 1
    scaled = frequencyHz * 1e-9; prefix = 'G';
elseif frequencyHz * 1e-6 >= 1
    scaled = frequencyHz * 1e-6; prefix = 'M';
elseif frequencyHz * 1e-3 >= 1
    scaled = frequencyHz * 1e-3; prefix = 'k';
else
    scaled = frequencyHz;        prefix = '';
end
tag = sprintf('%d_%sHZ', floor(scaled + 0.5), prefix);
end

% =========================================================================
% INTERRUPT
% =========================================================================

function n = interruptDefines(name, handler, source)
% The interrupt is named after its instance and maps to the IRQ of the source,
% e.g. APP_UART_RECEIVER_INT -> UC1_INT_IRQn and the handler to UC1_IRQHandler.
% source is the interrupt source as in SysConfig (e.g. 'UC1_INT'); all [] if empty.
if isempty(name)
    n.interrupt = []; n.interruptValue = [];
    n.interruptHandler = []; n.interruptHandlerValue = [];
    return;
end
n.interrupt      = name;
n.interruptValue = [source '_IRQn'];
n.interruptHandler = handler;
if endsWith(source, '_INT')
    n.interruptHandlerValue = [source(1:end-4) '_IRQHandler'];
else
    n.interruptHandlerValue = [source '_Handler'];
end
end

% =========================================================================
% SPI
% =========================================================================

function n = spiDefines(instName)
n.inst  = [instName '_INST'];
n.pico  = gpioPinGroup(instName, 'PICO');
n.poci  = gpioPinGroup(instName, 'POCI');
n.sclk  = gpioPinGroup(instName, 'SCLK');
n.cs0   = gpioPinGroup(instName, 'CS0');
n.cs    = gpioPinGroup(instName, 'CS');
end

% =========================================================================
% TIMER
% =========================================================================

function n = timerDefines(instName)
n.inst      = [instName '_INST'];
n.loadValue = [instName '_INST_LOAD_VALUE'];
end

% =========================================================================
% ADC
% =========================================================================

function n = adcDefines(instName)
n.inst       = [instName '_INST'];
n.base       = [instName '_BASE'];
n.resultInst = [instName '_RESULT_INST'];
n.resultBase = [instName '_RESULT_BASE'];
end

function n = adcSocDefines(socName)
n.soc        = socName;
n.adcInst    = [socName '_ADC_INST'];
n.adcBase    = [socName '_ADC_BASE'];
n.resultInst = [socName '_ADC_RESULT_INST'];
n.resultBase = [socName '_ADC_RESULT_BASE'];
n.channel    = [socName '_CHANNEL'];
end

% =========================================================================
% MCPWM
% =========================================================================

function n = mcpwmDefines(instName, cfg)
% Names and values follow dl_mcpwm_config.h.xdt (drivers/mcpwm).
n.inst        = [instName '_INST'];
n.instValue   = cfg.peripheral;
n.base        = [instName '_BASE'];
n.baseValue   = [cfg.peripheral '_BASE'];
n.period      = [instName '_PERIOD'];
n.periodValue = sprintf('%d', cfg.period);
n.tbphs       = [instName '_TBPHS'];
n.tbphsValue  = sprintf('%d', cfg.phaseShift);

% SysConfig name -> field: PWM1_CMPA -> pwm1CmpA, CMPC -> cmpC
regs = {'PWM1_CMPA' 'pwm1CmpA'; 'PWM1_CMPB' 'pwm1CmpB'; ...
        'PWM2_CMPA' 'pwm2CmpA'; 'PWM2_CMPB' 'pwm2CmpB'; ...
        'PWM3_CMPA' 'pwm3CmpA'; 'PWM3_CMPB' 'pwm3CmpB'; ...
        'CMPC'      'cmpC';     'CMPD'      'cmpD'};
for k = 1:size(regs, 1)
    n.(regs{k,2})            = [instName '_' regs{k,1}];
    n.([regs{k,2} 'Value'])  = sprintf('%d', cfg.compare.(regs{k,1}));
end
end

% =========================================================================
% UART HAL
% =========================================================================

function n = uartHalDefines(instName, cfg)
% Define names and values follow ti_sdk_hal_config.h.xdt (hal_drivers/uart).
%   SYSCFG_HAL_<inst>_HWREGPTR   hardware register pointer (UC<n>_INST_PTR)
%   SYSCFG_HAL_<inst>_PARITY     parity enum value
%   SYSCFG_HAL_<inst>_WORDLEN    word-length enum value
%   SYSCFG_HAL_<inst>_STOPBIT    stop-bits enum value
%   SYSCFG_HAL_<inst>_BAUD_BPS   baud rate in bps
%   SYSCFG_HAL_<inst>_ICLK_HZ   input clock in Hz
%   SYSCFG_HAL_<inst>_DIVRATIO  clock divide ratio
%   SYSCFG_HAL_<inst>_RTO_TICKS RX timeout ticks
%   SYSCFG_HAL_<inst>_LBK_EN    loopback enable
% Pin names use GPIO_<inst>_IOMUX_TX / GPIO_<inst>_IOMUX_RX (with IOMUX in name),
% matching the HAL header naming (distinct from the DL port/pin naming).
prefix = ['SYSCFG_HAL_' instName];
n.hwRegPtr      = [prefix '_HWREGPTR'];
n.hwRegPtrValue = sprintf('((void *)(%s_INST_PTR))', cfg.peripheral);

n.parity      = [prefix '_PARITY'];
n.parityValue = cfg.parity;

n.wordLen      = [prefix '_WORDLEN'];
n.wordLenValue = cfg.wordLength;

n.stopBit      = [prefix '_STOPBIT'];
n.stopBitValue = cfg.stopBits;

n.baudBps      = [prefix '_BAUD_BPS'];
n.baudBpsValue = sprintf('(%dU)', cfg.baudRate);

n.iclkHz      = [prefix '_ICLK_HZ'];
n.iclkHzValue = sprintf('(%dU)', cfg.frequencyHz);

n.divRatio      = [prefix '_DIVRATIO'];
n.divRatioValue = cfg.divRatio;

n.rtoTicks      = [prefix '_RTO_TICKS'];
n.rtoTicksValue = sprintf('(%dU)', cfg.rtoTicks);

n.lbkEn      = [prefix '_LBK_EN'];
n.lbkEnValue = cfg.lbkEn;

% Address-of expression for coder.opaque('Uart_Hal_InstanceType*', ...) —
% used by halWriteStep / halReadStep to call the SDK UART HAL API.
n.inst      = ['&' prefix '_Instance'];
n.instValue = [prefix '_Instance'];

useRx  = ~strcmp(cfg.direction, 'DL_UART_DIRECTION_TX');
useTx  = ~strcmp(cfg.direction, 'DL_UART_DIRECTION_RX');
useRts = any(strcmp(cfg.flowControl, {'DL_UART_FLOW_CONTROL_RTS', 'DL_UART_FLOW_CONTROL_RTS_CTS'}));
useCts = any(strcmp(cfg.flowControl, {'DL_UART_FLOW_CONTROL_CTS', 'DL_UART_FLOW_CONTROL_RTS_CTS'}));
n.rx  = uartHalPinDefines(instName, 'RX',  useRx,  cfg.pins, 'rxPin');
n.tx  = uartHalPinDefines(instName, 'TX',  useTx,  cfg.pins, 'txPin');
n.rts = uartHalPinDefines(instName, 'RTS', useRts, cfg.pins, 'rtsPin');
n.cts = uartHalPinDefines(instName, 'CTS', useCts, cfg.pins, 'ctsPin');
end

function t = uartHalPinDefines(instName, role, isUsed, pins, pinKey)
% IOMUX/PORT/PIN define names and values for one HAL UART pin role.
% HAL header uses GPIO_<inst>_IOMUX_<ROLE> (with IOMUX in the name), unlike
% the DL header which uses GPIO_<inst>_<ROLE>_PORT / GPIO_<inst>_<ROLE>_PIN.
t = halGpioPinGroup(instName, role);
t.portValue = []; t.pinValue = []; t.iomuxValue = []; t.iomuxFuncValue = [];
if ~isUsed || ~isfield(pins, pinKey)
    t.port = []; t.pin = []; t.iomux = []; t.iomuxFunc = [];
    return;
end
pad = pins.(pinKey).devicePinName;            % e.g. 'PA0'
[portNum, pinNum] = parseDevicePin(pad);
if isempty(portNum)
    unknown = '<?>';
    portValue = unknown; pinValue = unknown; iomuxValue = unknown; iomuxFuncValue = unknown;
else
    portValue      = sprintf('GPIO%d', portNum);
    pinValue       = sprintf('DL_GPIO_PIN_%d', pinNum);
    iomuxValue     = sprintf('(IOMUX_PINCM_%s)', pad);
    iomuxFuncValue = sprintf('IOMUX_%s_%s', pad, pins.(pinKey).peripheralPinName);
end
t.iomuxValue     = iomuxValue;
t.iomuxFuncValue = iomuxFuncValue;
t.portValue      = portValue;
t.pinValue       = pinValue;
end

% =========================================================================
% Shared helper
% =========================================================================

function t = gpioPinGroup(instName, role)
% Builds PORT/PIN/IOMUX/IOMUX_FUNC define names for one pin role.
% The asymmetry (role before PORT/PIN, role after IOMUX) mirrors the SDK XDT.
prefix = ['GPIO_' instName];
t.port      = [prefix '_' role '_PORT'];
t.pin       = [prefix '_' role '_PIN'];
t.iomux     = [prefix '_IOMUX_' role];
t.iomuxFunc = [prefix '_IOMUX_' role '_FUNC'];
end

function t = halGpioPinGroup(instName, role)
% Builds PORT/PIN/IOMUX/IOMUX_FUNC define names for one HAL UART pin role.
% HAL header uses IOMUX_<ROLE> naming (GPIO_<inst>_IOMUX_TX_PORT) for all four
% names, matching ti_sdk_hal_config.h.xdt output for hal_drivers/uart.
prefix = ['GPIO_' instName '_IOMUX_' role];
t.iomux     = prefix;
t.iomuxFunc = [prefix '_FUNC'];
t.port      = [prefix '_PORT'];
t.pin       = [prefix '_PIN'];
end
