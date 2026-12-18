classdef am13xDigitalOut < matlab.System & coder.ExternalDependency
%am13xDigitalOut Drive one SysConfig-initialized GPIO output pin.
%
%   A nonzero input drives the pin high (low with Invert), zero drives it low
%   (high with Invert). Pin direction, IOMUX and initial value are configured
%   by SysConfig. The port/pin macros come from the SysConfig JSON
%   (am13x.blocks.gpio.getInstance). The block dialog is this class: each
%   public property below is one dialog field. Pin is the SysConfig pin name;
%   it is checked against the model's SysConfig file at build time.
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
        % SysConfig name of the GPIO output pin, e.g. 'LED4'.
        Pin = 'LED4'
    end

    properties (Nontunable, Logical)
        % Drive the pin low for a nonzero input.
        Invert = false
    end

    methods (Access = protected)
        function stepImpl(obj, u)
            if isempty(coder.target)
                return;     % codegen only block
            end
            coder.cinclude('dl_gpio.h');
            coder.cinclude('hw_memmap.h');
            coder.cinclude('ti_sdk_dl_config.h');
            am13x.blocks.gpio.writeStep(coder.const(obj.Pin), coder.const(obj.Invert), u);
        end

        function num = getNumOutputsImpl(~)
            num = 0;
        end

        function icon = getIconImpl(obj)
            icon = sprintf('GPIO Out\n%s', obj.Pin);
        end
    end

    methods (Static, Access = protected)
        function groups = getPropertyGroupsImpl()
            % All properties plus a 'Select...' button for Pin.
            groups = am13x.blocks.getSelectGroup(mfilename('class'), 'Pin', ...
                @(b) am13x.blocks.gpio.getInstanceNames(b, 'OUTPUT'), ...
                'GPIO output pin');
        end

        function header = getHeaderImpl()
            header = matlab.system.display.Header('am13xDigitalOut', ...
                'Title', 'GPIO Out AM13x', ...
                'Text', 'Drives a GPIO pin initialized as output in SysConfig.', ...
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
            name = 'GPIO Out AM13x';
        end

        function supported = isSupportedContext(context)
            supported = context.isCodeGenTarget('rtw');
        end

        function updateBuildInfo(~, ~)
            % Header only driverlib calls, include paths come from the target
        end
    end
end
