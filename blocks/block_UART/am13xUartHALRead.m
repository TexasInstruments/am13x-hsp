classdef am13xUartHALRead < matlab.System & coder.ExternalDependency
%am13xUartHALRead Receive bytes from one SysConfig HAL-initialized UART.
%
%   Reads what is in the RX FIFO, up to MaxBytes, and never waits. Outputs are
%   data (uint8 column of MaxBytes, unused elements zero), count (uint32,
%   bytes received this step) and error (uint8 bit mask: 1 overrun, 2 break,
%   4 parity, 8 framing). UART configuration (baud rate, pins) is done by
%   SysConfig using the /hal_drivers/uart module; the instance pointer comes
%   from the SysConfig JSON (am13x.blocks.uart.getHalInstance).
%
%   The block dialog is this class: each public property below is one dialog
%   field.
%     Instance    SysConfig HAL UART instance name, e.g. 'APP_UART_HAL_0';
%                 checked against the model's SysConfig file at build time
%     MaxBytes    size of the data output, 1..256
%     SampleTime  -1 = inherited; positive = discrete step time in seconds
%     Framing     'Raw bytes' (default) or 'Fixed-size packets'
%     DataType    element type of a packet, e.g. uint16
%     PacketLength  elements per packet, 1..64
%     TimeoutPolls  steps without a byte before a partial packet is dropped
%
%   Fixed-size packets: the block collects PacketLength elements of DataType
%   (low byte first), keeps a partial packet between steps and drops it after
%   TimeoutPolls steps without a byte. data is the last complete packet (it
%   holds its value until the next one), count is the number of packets
%   completed in this step, error is unchanged. MaxBytes is then the number
%   of bytes taken from the RX FIFO per step; keep it at least as large as the
%   bytes that can arrive between two steps.
%
%   Compatibility rule: only ADD properties, each with a default that gives
%   the old behaviour. Never rename, remove or retype one, and keep the
%   number and order of ports for the same property values (see
%   blocks/AGENTS.md).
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

%#codegen

    properties (Nontunable)
        % SysConfig HAL UART instance name, e.g. 'APP_UART_HAL_0'.
        Instance = 'APP_UART_HAL_0'

        % Max bytes per step (1 to 256), also the size of the data output.
        % Most bytes taken from the RX FIFO in one step.
        MaxBytes = 1

        % Sample time in seconds (-1 = inherited).
        SampleTime = -1

        % How the received bytes are returned.
        % 'Raw bytes': data is the bytes taken from the FIFO this step.
        % 'Fixed-size packets': the block collects PacketLength elements of
        % DataType, keeps a partial packet between steps and returns the last
        % complete packet.
        Framing = 'Raw bytes'

        % Element type of a packet (Fixed-size packets only).
        % Elements are read low byte first, like the memcpy layout of the
        % sender.
        DataType = 'uint16'

        % Elements per packet (1 to 64, Fixed-size packets only).
        PacketLength = 1

        % Steps without a byte before a partial packet is dropped (1 to 255).
        % A lost byte then cannot misalign every later packet.
        TimeoutPolls = 3
    end

    properties (Constant, Hidden)
        FramingSet = matlab.system.StringSet({'Raw bytes', 'Fixed-size packets'})
        DataTypeSet = matlab.system.StringSet( ...
            {'uint8', 'int8', 'uint16', 'int16', 'uint32', 'int32', 'single'})
    end

    properties (Access = private)
        PktBuf  = zeros(1, 1, 'uint8')
        PktN    = uint32(0)
        PktIdle = uint32(0)
        PktLast = zeros(1, 1, 'uint8')
    end

    methods (Access = protected)
        function setupImpl(obj)
            % SYSCFG_DL_init() (called from ert_main before model_initialize)
            % sets up clocks and power but leaves HAL peripherals uninitialised.
            % SYSCFG_HAL_Init() configures baud rate, word length, and pinmux
            % for every /hal_drivers/* instance and must run once at startup.
            % The SYSCONFIG_WEAK attribute in ti_sdk_hal_config.c means a
            % second call is harmless if another HAL block already called it.
            if ~isempty(coder.target)
                coder.cinclude('ti_sdk_hal_config.h');
                coder.ceval('SYSCFG_HAL_Init');
            end
            obj.initPacketState();
        end

        function resetImpl(obj)
            obj.initPacketState();
        end

        function [data, count, err] = stepImpl(obj)
            maxBytes = coder.const(obj.MaxBytes);
            packetMode = coder.const(strcmp(obj.Framing, 'Fixed-size packets'));
            cls = coder.const(obj.DataType);
            if isempty(coder.target)
                data  = zeros(maxBytes, 1, 'uint8');
                count = uint32(0);
                err   = uint8(0);
                if packetMode
                    data = zeros(obj.PacketLength, 1, cls);
                end
            else
                coder.cinclude('am13x_uart_hal.h');
                coder.cinclude('ti_sdk_hal_config.h');
                [raw, rawCount, err] = am13x.blocks.uart.halReadStep(coder.const(obj.Instance), maxBytes);
                if packetMode
                    [obj.PktBuf, obj.PktN, obj.PktIdle, obj.PktLast, count] = ...
                        am13x.blocks.uart.assemblePackets(raw, rawCount, ...
                        obj.PktBuf, obj.PktN, obj.PktIdle, obj.PktLast, ...
                        uint32(obj.TimeoutPolls));
                    data = typecast(obj.PktLast, cls);
                else
                    data = raw;
                    count = rawCount;
                end
            end
        end

        function st = getSampleTimeImpl(obj)
            ts = obj.SampleTime;
            if ts == -1
                st = createSampleTime(obj, 'Type', 'Inherited');
            else
                st = createSampleTime(obj, 'Type', 'Discrete', ...
                    'SampleTime', ts);
            end
        end

        function num = getNumInputsImpl(~)
            num = 0;
        end

        function num = getNumOutputsImpl(~)
            num = 3;
        end

        function varargout = getOutputNamesImpl(~)
            varargout = {'data', 'count', 'error'};
        end

        function icon = getIconImpl(obj)
            icon = sprintf('UART HAL Read\n%s', obj.Instance);
        end

        function validatePropertiesImpl(obj)
            if ~(isnumeric(obj.MaxBytes) && isscalar(obj.MaxBytes) ...
                    && obj.MaxBytes == fix(obj.MaxBytes) ...
                    && obj.MaxBytes >= 1 && obj.MaxBytes <= 256)
                error('am13x:blocks:UartHALRead:MaxBytes', ...
                    'Max bytes must be an integer from 1 to 256.');
            end
            if ~(isnumeric(obj.PacketLength) && isscalar(obj.PacketLength) ...
                    && obj.PacketLength == fix(obj.PacketLength) ...
                    && obj.PacketLength >= 1 && obj.PacketLength <= 64)
                error('am13x:blocks:UartHALRead:PacketLength', ...
                    'Packet length must be an integer from 1 to 64.');
            end
            if ~(isnumeric(obj.TimeoutPolls) && isscalar(obj.TimeoutPolls) ...
                    && obj.TimeoutPolls == fix(obj.TimeoutPolls) ...
                    && obj.TimeoutPolls >= 1 && obj.TimeoutPolls <= 255)
                error('am13x:blocks:UartHALRead:TimeoutPolls', ...
                    'Timeout polls must be an integer from 1 to 255.');
            end
        end

        function flag = isInactivePropertyImpl(obj, prop)
            flag = false;
            if any(strcmp(prop, {'DataType', 'PacketLength', 'TimeoutPolls'}))
                flag = strcmp(obj.Framing, 'Raw bytes');
            end
        end

        function initPacketState(obj)
            % Packet buffers sized for the current DataType and PacketLength.
            pktBytes = obj.PacketLength * am13x.blocks.uart.typeBytes(obj.DataType);
            obj.PktBuf  = zeros(pktBytes, 1, 'uint8');
            obj.PktLast = zeros(pktBytes, 1, 'uint8');
            obj.PktN    = uint32(0);
            obj.PktIdle = uint32(0);
        end

        function [sz1, sz2, sz3] = getOutputSizeImpl(obj)
            if strcmp(obj.Framing, 'Fixed-size packets')
                sz1 = [max(1, obj.PacketLength) 1];
            else
                sz1 = [max(1, obj.MaxBytes) 1];
            end
            sz2 = [1 1];
            sz3 = [1 1];
        end

        function [dt1, dt2, dt3] = getOutputDataTypeImpl(obj)
            if strcmp(obj.Framing, 'Fixed-size packets')
                dt1 = obj.DataType;
            else
                dt1 = 'uint8';
            end
            dt2 = 'uint32';
            dt3 = 'uint8';
        end

        function [c1, c2, c3] = isOutputComplexImpl(~)
            c1 = false;
            c2 = false;
            c3 = false;
        end

        function [f1, f2, f3] = isOutputFixedSizeImpl(~)
            f1 = true;
            f2 = true;
            f3 = true;
        end
    end

    methods (Static, Access = protected)
        function groups = getPropertyGroupsImpl()
            % All properties plus a 'Select...' button for Instance.
            groups = am13x.blocks.getSelectGroup(mfilename('class'), 'Instance', ...
                @(b) am13x.blocks.uart.getHalInstanceNames(b, 'RX'), ...
                'UART HAL RX instance');
        end

        function header = getHeaderImpl()
            header = matlab.system.display.Header('am13xUartHALRead', ...
                'Title', 'UART HAL Read AM13x', ...
                'Text', 'Receives bytes from a SysConfig HAL UART.', ...
                'ShowSourceLink', false);
        end

        function simMode = getSimulateUsingImpl(~)
            simMode = 'Interpreted execution';
        end

        function isVisible = showSimulateUsingImpl()
            isVisible = false;
        end
    end

    methods (Static)
        function name = getDescriptiveName(~)
            name = 'UART HAL Read AM13x';
        end

        function supported = isSupportedContext(context)
            supported = context.isCodeGenTarget('rtw');
        end

        function updateBuildInfo(buildInfo, context)
            % am13x_uart_hal.h wraps the SDK UART HAL calls; the SDK include
            % paths come from the target.
            if context.isCodeGenTarget('rtw')
                buildInfo.addIncludePaths(fullfile(am13x.internal.getRootDir, 'include'));
            end
        end
    end
end
