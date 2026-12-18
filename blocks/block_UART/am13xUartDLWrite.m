classdef am13xUartDLWrite < matlab.System & coder.ExternalDependency
%am13xUartDLWrite Transmit bytes on one SysConfig-initialized UART.
%
%   Input is a uint8 vector, or an array of any other numeric type (uint16,
%   int16, uint32, int32, single, double, logical): each element is sent as its
%   bytes, low byte first, so a uint16 word goes out like a memcpy of the word.
%   The block waits for room in the TX FIFO for every byte, so all bytes are
%   sent and the output is the number of bytes sent (uint32). UART configuration (baud rate, pins) is done by SysConfig, the
%   instance macro comes from the SysConfig JSON (am13x.blocks.uart.getInstance).
%
%   The block dialog is this class: each public property below is one dialog
%   field. Instance is the SysConfig UART instance name; it is checked against
%   the model's SysConfig file at build time.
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
        % SysConfig UART instance name, e.g. 'APP_UART_0'.
        Instance = 'APP_UART_0'
    end

    methods (Access = protected)
        function written = stepImpl(obj, u)
            written = uint32(0);
            if isempty(coder.target)
                return;
            end
            coder.cinclude('dl_unicomm.h');
            coder.cinclude('dl_unicommuart.h');
            coder.cinclude('ti_sdk_dl_config.h');
            written = am13x.blocks.uart.writeStep(coder.const(obj.Instance), u);
        end

        function validateInputsImpl(~, u)
            if ~(isnumeric(u) || islogical(u)) || ~isreal(u) || isa(u, 'half') ...
                    || isa(u, 'int64') || isa(u, 'uint64')
                error('am13x:blocks:UartWrite:InputType', ...
                    ['UART Write AM13x input must be uint8, or a real ' ...
                    'numeric or logical type of 8 to 32 bits (or double).']);
            end
        end

        function flag = isInputSizeMutableImpl(~, ~)
            flag = true;
        end

        function num = getNumInputsImpl(~)
            num = 1;
        end

        function varargout = getInputNamesImpl(~)
            varargout = {'data'};
        end

        function num = getNumOutputsImpl(~)
            num = 1;
        end

        function varargout = getOutputNamesImpl(~)
            varargout = {'written'};
        end

        function icon = getIconImpl(obj)
            icon = sprintf('UART Write\n%s', obj.Instance);
        end

        function sz = getOutputSizeImpl(~)
            sz = [1 1];
        end

        function dt = getOutputDataTypeImpl(~)
            dt = 'uint32';
        end

        function flag = isOutputComplexImpl(~)
            flag = false;
        end

        function flag = isOutputFixedSizeImpl(~)
            flag = true;
        end
    end

    methods (Static, Access = protected)
        function groups = getPropertyGroupsImpl()
            % All properties plus a 'Select...' button for Instance.
            groups = am13x.blocks.getSelectGroup(mfilename('class'), 'Instance', ...
                @(b) am13x.blocks.uart.getInstanceNames(b, 'TX'), ...
                'UART TX instance');
        end

        function header = getHeaderImpl()
            header = matlab.system.display.Header('am13xUartDLWrite', ...
                'Title', 'UART Write AM13x', ...
                'Text', 'Blocking send on a UART (using the DL_UART driverlib API). Waits for FIFO room for each byte.', ...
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
            name = 'UART Write AM13x';
        end

        function supported = isSupportedContext(context)
            supported = context.isCodeGenTarget('rtw');
        end

        function updateBuildInfo(~, ~)
            % Header only driverlib calls, include paths come from the target
        end
    end
end
