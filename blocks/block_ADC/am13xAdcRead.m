classdef am13xAdcRead < matlab.System & coder.ExternalDependency
%am13xAdcRead Read the first N SOCs of one SysConfig-initialized ADC instance.
%
%   One uint16 output port per SOC, SOC0 .. SOC<N-1>, where N is the Number
%   of SOCs set on the block. The block does not need SysConfig to set N:
%   a model can be built before its SysConfig file exists. N may be lower
%   than the SOCs configured in SysConfig (the rest are not read). The build
%   errors if N is higher, see am13x.blocks.adc.checkModel. Sequencers are
%   fired automatically based on the SysConfig JSON configuration.
%
%   The block dialog is this class: each public property below is one dialog
%   field.
%     Instance    SysConfig ADC instance name, e.g. 'APP_ADC_0'
%     NumSocs     number of output ports (1..16), SOC0 .. SOC<NumSocs-1>
%     SampleTime  -1 = inherited, hardware-trigger mode (the sequencer is not
%                 forced, only the results are read; place the block in a
%                 subsystem called by an interrupt handler);
%                 positive = discrete step time in seconds, software trigger
%   The ports follow NumSocs (getNumOutputsImpl, getOutputNamesImpl), so there
%   is no mask and no port callback. Instance is checked against the model's
%   SysConfig file at build time (am13x.blocks.adc.checkModel).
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
        % SysConfig ADC instance name, e.g. 'APP_ADC_0'.
        Instance = 'APP_ADC_0'

        % Number of SOCs to read (1 to 16), one output port each.
        % The ports are SOC0 .. SOC<NumSocs-1>. It may be lower than the
        % SOCs configured in SysConfig; the build errors if it is higher.
        NumSocs = 1

        % Sample time in seconds (-1 = inherited, hardware-trigger mode).
        SampleTime = -1
    end

    methods (Access = protected)
        function setupImpl(obj)
            % Power up the ADC analog core and wait for VREF to settle.
            % Runs once during model initialization (before the first step).
            % The 5 ms delay is mandatory for the internal bandgap reference
            % to stabilize -- all SDK examples enforce it after DL_ADC_powerUp.
            if isempty(coder.target)
                return;
            end
            coder.cinclude('dl_adc.h');
            coder.cinclude('ti_sdk_dl_config.h');
            adc = coder.const(feval('am13x.blocks.adc.getInstance', obj.Instance));
            coder.ceval('DL_ADC_powerUp', ...
                coder.opaque('ADC_Regs*', adc.instDefine));
            coder.ceval('DEVICE_DELAY_US', int32(5000));
        end

        function varargout = stepImpl(obj)
            if ~isempty(coder.target)
                coder.cinclude('dl_adc.h');
                coder.cinclude('ti_sdk_dl_config.h');
            end
            numOutputs = coder.const(obj.NumSocs);
            if isempty(coder.target)
                % Simulation: return zeros (no hardware available).
                for outIdx = 1:numOutputs
                    varargout{outIdx} = uint16(0);
                end
            else
                % Inherited sample time (-1) = hardware-trigger mode: do not force
                % the sequencer, only read the results the trigger produced.
                hw = coder.const(obj.SampleTime == -1);
                [varargout{1:numOutputs}] = am13x.blocks.adc.readAllStep(obj.Instance, numOutputs, hw);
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

        function validatePropertiesImpl(obj)
            if ~(isscalar(obj.NumSocs) && isnumeric(obj.NumSocs) ...
                    && obj.NumSocs == fix(obj.NumSocs) ...
                    && obj.NumSocs >= 1 && obj.NumSocs <= 16)
                error('am13x:adc:BadNumSocs', ...
                    'Number of SOCs must be an integer from 1 to 16.');
            end
        end

        function num = getNumInputsImpl(~)
            num = 0;
        end

        function varargout = getOutputNamesImpl(obj)
            % SOC names plus channel and pin from SysConfig, e.g. SOC0/Ch15/PA16.
            varargout = am13x.blocks.adc.getSocLabels(obj.Instance, ...
                getNumOutputsImpl(obj));
        end

        function icon = getIconImpl(obj)
            icon = sprintf('ADC Read\n%s\n%d SOC(s)', obj.Instance, obj.NumSocs);
        end

        function numOutputs = getNumOutputsImpl(obj)
            % Return NumSocs directly -- a direct Nontunable property access
            % is accepted as a constant by the Simulink codegen checker.
            numOutputs = obj.NumSocs;
            if isnan(numOutputs) || numOutputs < 1
                numOutputs = 1;
            end
        end

        function varargout = getOutputSizeImpl(~)
            for outIdx = 1:nargout
                varargout{outIdx} = [1 1];
            end
        end

        function varargout = getOutputDataTypeImpl(~)
            for outIdx = 1:nargout
                varargout{outIdx} = 'uint16';
            end
        end

        function varargout = isOutputComplexImpl(~)
            for outIdx = 1:nargout
                varargout{outIdx} = false;
            end
        end

        function varargout = isOutputFixedSizeImpl(~)
            for outIdx = 1:nargout
                varargout{outIdx} = true;
            end
        end
    end

    methods (Static, Access = protected)
        function groups = getPropertyGroupsImpl()
            % All properties plus a 'Select...' button for Instance.
            groups = am13x.blocks.getSelectGroup(mfilename('class'), 'Instance', ...
                @(b) am13x.blocks.adc.getInstanceNames(b), ...
                'ADC instance');
        end

        function header = getHeaderImpl()
            header = matlab.system.display.Header('am13xAdcRead', ...
                'Title', 'ADC Read AM13x', ...
                'Text', ['Reads SOC0 .. SOC<N-1> of one SysConfig ADC instance ' ...
                    '(software-triggered, polling). One uint16 output per SOC.'], ...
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
            name = 'ADC Read AM13x';
        end

        function supported = isSupportedContext(context)
            supported = context.isCodeGenTarget('rtw');
        end

        function updateBuildInfo(~, ~)
            % Header-only driverlib calls; include paths come from the target.
        end
    end
end
