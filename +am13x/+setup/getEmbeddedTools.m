classdef getEmbeddedTools
    %GETEMBEDDEDTOOLS  Detects and selects tool paths for the AM13x HSP.
    %
    %   toolPaths = am13x.setup.getEmbeddedTools().run()
    %
    %   Returns a struct with fields:
    %     .am13sdk   - path to the latest detected AM13x SDK
    %     .tiClang   - path to recommended TI ARM Clang compiler
    %     .sysconfig - path to recommended SysConfig
    %     .ccs       - path to recommended (or latest) CCS
    %     .iar       - path to recommended (or latest) IAR
    %     .gcc       - path to SDK-recommended GCC ARM toolchain (or latest/default)
    %
    %   The public helpers (selectMandatoryTools, selectPreferredTools,
    %   readSdkRecommendedVersions, readSDKDependencyVersionFromMakefile) can
    %   also be called independently when the SDK path is already known:
    %
    %   obj = am13x.setup.getEmbeddedTools();
    %   [tiClangVer, syscfgVer] = obj.readSdkRecommendedVersions(sdkPath);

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

    % =====================================================================
    % Public interface
    % =====================================================================
    methods (Access = public)

        % -----------------------------------------------------------------
        function toolPaths = run(obj)
            %RUN  Auto-detect all tools and return selected paths.
            raw = am13x.setup.detectEmbeddedTools().detect();

            chosenSdkPath = obj.selectLatestSdk(raw.am13x);
            fprintf('Chosen AM13x SDK: %s\n', chosenSdkPath);

            [recTiClangVer, recSyscfgVer]     = obj.readSdkRecommendedVersions(chosenSdkPath);
            [recCcsVer, recIarVer, recGccVer] = obj.readSDKDependencyVersionFromMakefile(chosenSdkPath);

            [chosenTiClangPath, chosenSyscfgPath] = obj.selectMandatoryTools( ...
                raw.tiClang, raw.sysconfig, recTiClangVer, recSyscfgVer);
            [chosenCcsPath, chosenIarPath] = obj.selectPreferredTools( ...
                raw.ccs, raw.iar, recCcsVer, recIarVer);
            chosenGccPath = obj.selectGCCArm(raw.gcc, recGccVer);

            toolPaths.am13sdk   = chosenSdkPath;
            toolPaths.tiClang   = chosenTiClangPath;
            toolPaths.sysconfig = chosenSyscfgPath;
            toolPaths.ccs       = chosenCcsPath;
            toolPaths.iar       = chosenIarPath;
            toolPaths.gcc       = chosenGccPath;
        end

        % -----------------------------------------------------------------
        function [chosenTiClangPath, chosenSyscfgPath] = selectMandatoryTools(obj, ...
                tiClangEntries, syscfgEntries, recTiClangVer, recSyscfgVer)
            %SELECTMANDATORYTOOLS  Pick TI ARM Clang + SysConfig matching the SDK's
            %   recommended versions. Falls back to latest installed with a warning
            %   if the recommended version is not found.
            chosenTiClangPath = '';
            if isempty(tiClangEntries)
                fprintf('Unable to detect TI ARM Clang.\n');
            else
                if ~isempty(recTiClangVer)
                    for i = 1 : numel(tiClangEntries)
                        if contains(tiClangEntries(i).location, recTiClangVer)
                            chosenTiClangPath = tiClangEntries(i).location;
                            break
                        end
                    end
                end
                if isempty(chosenTiClangPath)
                    if ~isempty(recTiClangVer)
                        warning('[getEmbeddedTools] TI ARM Clang %s is necessary for HSP to work properly. Using latest.', recTiClangVer);
                    end
                    chosenTiClangPath = obj.latestDotVersionEntry(tiClangEntries).location;
                end
            end

            chosenSyscfgPath = '';
            if isempty(syscfgEntries)
                fprintf('Unable to detect SysConfig.\n');
            else
                if ~isempty(recSyscfgVer)
                    for i = 1 : numel(syscfgEntries)
                        if strcmp(syscfgEntries(i).version, recSyscfgVer)
                            chosenSyscfgPath = syscfgEntries(i).location;
                            break
                        end
                    end
                end
                if isempty(chosenSyscfgPath)
                    if ~isempty(recSyscfgVer)
                        warning('[getEmbeddedTools] SysConfig %s is necessary for HSP to work properly. Using latest.', recSyscfgVer);
                    end
                    chosenSyscfgPath = obj.latestDotVersionEntry(syscfgEntries).location;
                end
            end
        end

        % -----------------------------------------------------------------
        function chosenGccPath = selectGCCArm(obj, gccEntries, recGccVer)
            %SELECTGCCARM  Pick the GCC ARM toolchain matching the SDK recommended
            %   version from imports_<series>.mk (GCC_ARM_TOOLCHAIN_VERSION).
            %   Falls back to latest detected, then to default path.
            %
            %   recGccVer is the folder name e.g.:
            %     'arm-gnu-toolchain-15.2.rel1-mingw-w64-x86_64-arm-none-eabi'
            if nargin < 3, recGccVer = ''; end
            DEFAULT_GCC_PATH = 'C:\arm-gnu-toolchain-15.2.rel1-mingw-w64-x86_64-arm-none-eabi';
            chosenGccPath = '';

            if ~isempty(gccEntries)
                % Try to match SDK recommended version first
                if ~isempty(recGccVer)
                    for i = 1 : numel(gccEntries)
                        [~, folderName] = fileparts(gccEntries(i).location);
                        if strcmpi(folderName, recGccVer)
                            chosenGccPath = gccEntries(i).location;
                            fprintf('Chosen GCC ARM (SDK recommended): %s\n', chosenGccPath);
                            return
                        end
                    end
                    fprintf('[getEmbeddedTools] Recommended GCC ARM %s not found. Using latest.\n', recGccVer);
                end
                % Fall back to latest detected
                best = obj.latestDotVersionEntry(gccEntries);
                chosenGccPath = best.location;
                fprintf('Chosen GCC ARM: %s\n', chosenGccPath);
            else
                % Nothing detected -- use default path if it exists
                gccExe = fullfile(DEFAULT_GCC_PATH, 'bin', 'arm-none-eabi-gcc.exe');
                if exist(gccExe, 'file') == 2
                    chosenGccPath = DEFAULT_GCC_PATH;
                    fprintf('[getEmbeddedTools] GCC ARM not detected, using default path: %s\n', DEFAULT_GCC_PATH);
                else
                    fprintf('[getEmbeddedTools] GCC ARM not detected and default path not found.\n');
                end
            end
        end

        function [chosenCcsPath, chosenIarPath] = selectPreferredTools(obj, ...
                ccsEntries, iarEntries, recCcsVer, recIarVer)
            %SELECTPREFERREDTOOLS  Pick CCS + IAR matching the SDK's recommended
            %   versions, falling back to the latest installed if not found.
            chosenCcsPath = '';
            if isempty(ccsEntries)
                fprintf('Unable to detect CCS.\n');
            else
                for i = 1 : numel(ccsEntries)
                    [~, folderName] = fileparts(ccsEntries(i).location);
                    if strcmpi(folderName, recCcsVer)
                        chosenCcsPath = ccsEntries(i).location;
                        break
                    end
                end
                if isempty(chosenCcsPath)
                    if ~isempty(recCcsVer)
                        fprintf('[getEmbeddedTools] Recommended CCS %s not found. Using latest.\n', recCcsVer);
                    end
                    chosenCcsPath = obj.latestDotVersionEntry(ccsEntries).location;
                end
            end

            chosenIarPath = '';
            if isempty(iarEntries)
                fprintf('Unable to detect IAR.\n');
            else
                for i = 1 : numel(iarEntries)
                    if strncmp(iarEntries(i).version, recIarVer, numel(recIarVer))
                        chosenIarPath = iarEntries(i).location;
                        break
                    end
                end
                if isempty(chosenIarPath)
                    if ~isempty(recIarVer)
                        fprintf('[getEmbeddedTools] Recommended IAR %s not found. Using latest.\n', recIarVer);
                    end
                    chosenIarPath = obj.latestDotVersionEntry(iarEntries).location;
                end
            end
        end

        % -----------------------------------------------------------------
        function [ccsVer, iarVer, gccVer] = readSDKDependencyVersionFromMakefile(~, sdkPath)
            %READSDKDEPENDENCYVERSIONFROMMAKEFILE  Read the tool versions that are
            %   compatible with this SDK release from imports_<series>.mk.
            %   The makefile declares the exact CCS, IAR and GCC ARM toolchain
            %   versions validated against this SDK.
            ccsVer = '';
            iarVer = '';
            gccVer = '';
            if isempty(sdkPath), return, end
            % One imports file per series; the SDK declares the same tool versions in each
            fid = -1;
            for series = {am13x.internal.seriesInfo('all').sdkDevicePath}
                fid = fopen(fullfile(sdkPath, ['imports_' series{1} '.mk']), 'r');
                if fid ~= -1, break, end
            end
            if fid == -1, return, end
            while ~feof(fid)
                line = strtrim(fgetl(fid));
                tok = regexp(line, '^CCS_VERSION\s*=\s*(.+)$', 'tokens', 'once');
                if ~isempty(tok), ccsVer = strtrim(tok{1}); end
                tok = regexp(line, '^IAR_ARM_TOOLCHAIN_VERSION\s*=\s*(.+)$', 'tokens', 'once');
                if ~isempty(tok), iarVer = strtrim(tok{1}); end
                tok = regexp(line, '^GCC_ARM_TOOLCHAIN_VERSION\s*=\s*(.+)$', 'tokens', 'once');
                if ~isempty(tok), gccVer = strtrim(tok{1}); end
            end
            fclose(fid);
        end

        % -----------------------------------------------------------------
        function [tiClangVer, syscfgVer] = readSdkRecommendedVersions(~, sdkPath)
            %READSDKRECOMMENDEDVERSIONS  Read recommended ti_cgt_tiarmclang and
            %   sysconfig versions from the SDK's package.tirex.json.
            tiClangVer = '';
            syscfgVer  = '';
            if isempty(sdkPath), return, end
            jsonFile = fullfile(sdkPath, '.metadata', '.tirex', 'package.tirex.json');
            fid = fopen(jsonFile, 'r');
            if fid == -1, return, end
            raw = fread(fid, inf, 'char=>char')';
            fclose(fid);
            data = jsondecode(raw);
            if isstruct(data), data = {data}; end
            if isempty(data), return, end
            if ~isfield(data{1}, 'dependencies'), return, end
            deps = data{1}.dependencies;
            if isstruct(deps), deps = num2cell(deps); end
            for i = 1 : numel(deps)
                d = deps{i};
                if ~isfield(d, 'packageId') || ~isfield(d, 'version'), continue, end
                if strcmpi(d.packageId, 'ti_cgt_tiarmclang')
                    tiClangVer = d.version;
                elseif strcmpi(d.packageId, 'sysconfig')
                    syscfgVer = d.version;
                end
            end
        end

    end % public methods

    % =====================================================================
    % Private helpers
    % =====================================================================
    methods (Access = private)

        function path = selectLatestSdk(obj, sdkEntries)
            path = '';
            if isempty(sdkEntries), return, end
            hasVersion = ~cellfun(@isempty, {sdkEntries.version});
            valid = sdkEntries(hasVersion);
            if isempty(valid), return, end
            best = 1;
            for i = 2 : numel(valid)
                if obj.isNewer(valid(i).version, valid(best).version)
                    best = i;
                end
            end
            path = valid(best).location;
        end

        function tf = isNewer(~, a, b)
            tf = false;
            aNums = cellfun(@str2double, strsplit(a, '_'));
            bNums = cellfun(@str2double, strsplit(b, '_'));
            n = max(numel(aNums), numel(bNums));
            aNums(end+1:n) = 0;
            bNums(end+1:n) = 0;
            for i = 1:n
                if aNums(i) > bNums(i), tf = true; return; end
                if aNums(i) < bNums(i),             return; end
            end
        end

        function best = latestDotVersionEntry(obj, entries)
            best = entries(1);
            for i = 2 : numel(entries)
                if obj.isNewerDot(entries(i).version, best.version)
                    best = entries(i);
                end
            end
        end

        function tf = isNewerDot(~, a, b)
            tf = false;
            aNums = cellfun(@str2double, strsplit(regexp(a, '[\d.]+', 'match', 'once'), '.'));
            bNums = cellfun(@str2double, strsplit(regexp(b, '[\d.]+', 'match', 'once'), '.'));
            n = max(numel(aNums), numel(bNums));
            aNums(end+1:n) = 0;
            bNums(end+1:n) = 0;
            for i = 1:n
                if aNums(i) > bNums(i), tf = true; return; end
                if aNums(i) < bNums(i),             return; end
            end
        end

    end % private methods

end % classdef
