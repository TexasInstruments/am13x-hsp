classdef am13xDigitalIn < matlab.System & coder.ExternalDependency
%am13xDigitalIn Read one SysConfig-initialized GPIO input pin.
%
%   Output is 1 when the pin reads high, else 0, in the selected data type.
%   Pin configuration is done by SysConfig. The port/pin macros come from
%   the SysConfig JSON (am13x.blocks.gpio.getInstance). The block dialog is
%   this class: each public property below is one dialog field. Pin is the
%   SysConfig pin name; it is checked against the model's SysConfig file at
%   build time.
%
%   Compatibility rule: only ADD properties, each with a default that gives
%   the old behaviour. Never rename, remove or retype one (see blocks/AGENTS.md).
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
        % SysConfig name of the GPIO input pin, e.g. 'BUTTON'.
        Pin = 'BUTTON'

        % Block output data type.
        OutputDataType = 'boolean'

        % Sample time in seconds (-1 = inherited).
        SampleTime = -1
    end

    properties (Constant, Hidden)
        OutputDataTypeSet = matlab.system.StringSet( ...
            {'boolean', 'uint8', 'uint16', 'uint32', 'single', 'double'})
    end

    methods (Access = protected)
        function y = stepImpl(obj)
            if ~isempty(coder.target)
                coder.cinclude('dl_gpio.h');
                coder.cinclude('hw_memmap.h');
                coder.cinclude('ti_sdk_dl_config.h');
            end
            % simulinkToMatlabType converts the Simulink type string (e.g.
            % 'uint8', 'boolean', 'double') to the matching MATLAB class
            % name used by zeros() and cast().
            cls = am13x.blocks.simulinkToMatlabType(obj.OutputDataType);
            if isempty(coder.target)
                % Simulation: return a zero of the correct type so
                % downstream blocks see the right data type without
                % requiring hardware.
                y = zeros(1, 1, cls);
            else
                % Code generation: read the GPIO pin (returns logical 0/1)
                % and cast to the data type the user selected.
                y = cast(am13x.blocks.gpio.readStep(coder.const(obj.Pin)), cls);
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

        function sz = getOutputSizeImpl(~)
            sz = [1 1];
        end

        function dt = getOutputDataTypeImpl(obj)
            dt = obj.OutputDataType;
        end

        function icon = getIconImpl(obj)
            icon = sprintf('GPIO In\n%s', obj.Pin);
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
            % All properties plus a 'Select...' button for Pin.
            groups = am13x.blocks.getSelectGroup(mfilename('class'), 'Pin', ...
                @(b) am13x.blocks.gpio.getInstanceNames(b, 'INPUT'), ...
                'GPIO input pin');
        end

        function header = getHeaderImpl()
            header = matlab.system.display.Header('am13xDigitalIn', ...
                'Title', 'GPIO In AM13x', ...
                'Text', 'Reads a SysConfig GPIO input pin.', ...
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
            name = 'GPIO In AM13x';
        end

        function supported = isSupportedContext(context)
            supported = context.isCodeGenTarget('rtw');
        end

        function updateBuildInfo(~, ~)
            % Header only driverlib calls, include paths come from the target
        end
    end
end
