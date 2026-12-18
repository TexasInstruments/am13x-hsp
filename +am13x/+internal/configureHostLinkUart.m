function uart = configureHostLinkUart(mdl, buildInfo)
%CONFIGUREHOSTLINKUART Use the SysConfig HAL UART for PIL and External mode.
%
%   uart = am13x.internal.configureHostLinkUart(mdl, buildInfo)
%
%   mdl        name of the model that is built
%   buildInfo  RTW.BuildInfo of the build
%
%   The serial driver of PIL and External mode (src/rtiostream_serial_am13x.c)
%   has no UART settings of its own. It uses a HAL UART (/hal_drivers/uart)
%   of the model's SysConfig file. This function finds that UART, gives its
%   instance name and UNICOMM number to the driver (-DAM13x_HOST_UART_NAME and
%   -DAM13x_HOST_UART_UC) and sets the host baud rate preference to the baud
%   rate configured in SysConfig, so both sides of the link match.
%
%   The UART is chosen like this: the only HAL UART of the file; with several,
%   the one on PA0/PA1 (the LaunchPad debug COM port); otherwise an error
%   lists the names. Errors if the file has no HAL UART.
%
%   Simulink reuses the compiled PIL firmware when the model did not change, also
%   after the baud rate in the .syscfg changed. This function compares the baud rate
%   with the one the firmware was built with (instrumented/ti_sdk_hal_config.h in
%   the build folder) and errors (am13x:internal:configureHostLinkUart:StaleFirmware)
%   when they differ. The fix is to delete the build folder.
%
%   Returns the parsed instance struct (am13x.syscfgExport.parsePeripheral,
%   'uart_hal').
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

[jsonPath, status] = am13x.blocks.getSyscfgJsonPath(mdl, mdl);
if ~ismember(status, {'ok', 'stale'})
    error('am13x:internal:configureHostLinkUart:NoSyscfgData', ...
        ['PIL and External mode take the serial port from the SysConfig file, ' ...
         'but no SysConfig data was found for model "%s" (%s).'], mdl, status);
end

uarts = am13x.syscfgExport.parsePeripheral(jsonPath, 'uart_hal');
if isempty(uarts)
    error('am13x:internal:configureHostLinkUart:NoHalUart', ...
        ['PIL and External mode need a HAL UART in the SysConfig file of model "%s". ' ...
         'Add the module "UART" under HAL Drivers (/hal_drivers/uart) and assign ' ...
         'it to the pins of the serial port, PA0 (TX) and PA1 (RX) on the LaunchPad.'], mdl);
end

uart = pickUart(uarts, mdl);

ucNumber = regexp(uart.peripheral, '^UC(\d+)$', 'tokens', 'once');
if isempty(ucNumber)
    error('am13x:internal:configureHostLinkUart:UnknownPeripheral', ...
        'HAL UART "%s" uses peripheral "%s"; expected UC<n>.', uart.name, uart.peripheral);
end

% The line timeout of the serial driver flushes short packets. Ticks above 15 do not
% fit the 4-bit RX timeout field of the UART, which then reads as 0 (disabled).
if isfield(uart, 'RxInterruptTimeoutTicks') && ~ismember(uart.RxInterruptTimeoutTicks, 1:15)
    error('am13x:internal:configureHostLinkUart:RxTimeout', ...
        ['HAL UART "%s": Rx Interrupt Timeout Ticks is %d. PIL and External mode need 1 to 15 ' ...
         '(the SysConfig default of 16 turns the timeout off). Set it to 8.'], ...
        uart.name, uart.RxInterruptTimeoutTicks);
end

addDefines(buildInfo, ['-DAM13x_HOST_UART_NAME=' uart.name]);
addDefines(buildInfo, ['-DAM13x_HOST_UART_UC=' ucNumber{1}]);

% SysConfig is the source of truth for the baud rate. The host side reads this
% preference when it connects.
setpref('AM13xPILpref', 'Baud', num2str(uart.BaudRateBps));
fprintf('### PIL/External mode serial link: SysConfig UART %s (%s), %d baud\n', ...
    uart.name, uart.peripheral, uart.BaudRateBps);

errorIfFirmwareBaudDiffers(mdl, uart);
end

function errorIfFirmwareBaudDiffers(mdl, uart)
% Simulink reuses the compiled PIL firmware when the model did not change, also
% after the baud rate in the .syscfg changed. The host then talks at the new baud
% rate to firmware built with the old one, and PIL times out. The firmware keeps
% its own copy of ti_sdk_hal_config.h in the "instrumented" folder, compare that.
try
    buildDir = RTW.getBuildDir(mdl).BuildDirectory;
catch
    return;
end
header = fullfile(buildDir, 'instrumented', 'ti_sdk_hal_config.h');
if ~isfile(header)
    return;
end
tok = regexp(fileread(header), ...
    ['SYSCFG_HAL_' uart.name '_BAUD_BPS\s+\((\d+)U?\)'], 'tokens', 'once');
if isempty(tok) || str2double(tok{1}) == uart.BaudRateBps
    return;
end
error('am13x:internal:configureHostLinkUart:StaleFirmware', ...
    ['The baud rate of SysConfig UART %s is %d, but the PIL firmware of model "%s" was built with %d. ' ...
     'Simulink did not rebuild it, so PIL would time out. Delete the folder\n    %s\n' ...
     'and run again.'], uart.name, uart.BaudRateBps, mdl, str2double(tok{1}), buildDir);
end

function uart = pickUart(uarts, mdl)
if isscalar(uarts)
    uart = uarts;
    return;
end
onDebugPins = arrayfun(@(u) usesDebugPins(u), uarts);
if nnz(onDebugPins) == 1
    uart = uarts(onDebugPins);
    return;
end
error('am13x:internal:configureHostLinkUart:Ambiguous', ...
    ['The SysConfig file of model "%s" has several HAL UARTs (%s). PIL and ' ...
     'External mode need exactly one on PA0/PA1, the LaunchPad debug COM port.'], ...
    mdl, strjoin({uarts.name}, ', '));
end

function yes = usesDebugPins(uart)
pins = {};
if isfield(uart, 'pins')
    if isfield(uart.pins, 'rxPin') && isfield(uart.pins.rxPin, 'devicePinName')
        pins{end+1} = uart.pins.rxPin.devicePinName;
    end
    if isfield(uart.pins, 'txPin') && isfield(uart.pins.txPin, 'devicePinName')
        pins{end+1} = uart.pins.txPin.devicePinName;
    end
end
yes = any(ismember(pins, {'PA0', 'PA1'}));
end
