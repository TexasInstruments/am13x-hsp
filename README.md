<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://www.ti.com/content/dam/ticom/images/identities/ti-brand/ti-logo-hz-1c-white.svg" width="300">
  <img alt="Texas Instruments Logo" src="https://www.ti.com/content/dam/ticom/images/identities/ti-brand/ti-hz-2c-pos-rgb.svg" width="300">
</picture>

# Embedded Coder Support Package for Texas Instruments AM13x Microcontroller

This repository contains TI's Embedded Coder Support Package for AM13x Microcontroller, enabling Model-Based Design workflows for real-time control applications.

[Summary](#summary) | [Features](#features) | [Supported Devices](#supported-devices) | [Setup Instructions](#setup-instructions) | [Build Instructions](#build-instructions) | [Licensing](#licensing) | [Contributions](#contributions) | [Developer Resources](#developer-resources)
</div>

## Summary

Design models in Simulink, generate code using Embedded Coder, and run the executables on AM13x devices designed for real-time control applications without using manual programming. Apply industry-proven techniques for Model-Based Design to verify that the algorithms work during simulation and then implement the algorithms as standalone applications on the AM13x platforms using automatic code generation. By default, the generated code is ANSI/ISO C/C++.

## Features

- Code Replacement Library (CRL) for Trigonometric Math Unit (TMU)
- TI System Configuration Tool (SysConfig) integration
- TI CCS IDE project creation
- Processor-in-the-loop (PIL) with Profiling
- Monitor and tune (External mode)
- Hardware Interrupt block for custom interrupt handlers
- Peripheral blocks: GPIO In/Out, ADC Read, PWM, UART (driverlib and HAL) Read/Write
- SysConfig parameter export (`syscfg_all_params.json`) so blocks read instance names and pins from the `.syscfg`
- Support for AI coding agents (`AGENTS.md`, skills, `am13x.agent.*` functions)

**Supported Toolchains:**
- TI ARM Clang
- IAR
- ARM GNU Compiler Collection (GCC)

## Supported Devices

- [AM13E230x LaunchPad](https://www.ti.com/tool/LP-AM13E230)
- AM13E232x LaunchPad (AM13E232N9, TI ARM Clang only)

## Setup Instructions

### Requirements:

| # | Name | Version | Download Links |
|---|------|---------|----------------|
| 1 | Code Composer Studio | 21.1.0 | https://dr-download.ti.com/software-development/ide-configuration-compiler-or-debugger/MD-J1VdearkvK/21.1.0/CCS_21.1.0.00012_win.zip |
| 2 | TI-ARM-CLANG compiler | v5.1.1.LTS | Included with CCS (e.g., ccs2110\ccs\tools\compiler\ti-cgt-armllvm_5.1.1.LTS) |
| 3 | ARM GNU Compiler Collection | 15.2.rel1 | https://developer.arm.com/-/media/Files/downloads/gnu/15.2.rel1/binrel/arm-gnu-toolchain-15.2.rel1-mingw-w64-x86_64-arm-none-eabi.zip |
| 4 | IAR Embedded Workbench for Arm | 9.70.1 | https://updates.iar.com/?product=EWARM<br>[Patch](https://netstorage.iar.com/FileStore/STANDARD/001/004/200/ti_patch_AM13E230x_2_20260304.zip) if EWARM v9.70 or lesser |
| 5 | AM13E2X-SDK | 26_02_00_06 | https://dr-download.ti.com/software-development/software-development-kit-sdk/MD-RnlgGIB5Yq/26.02.00.06.STS/am13e2x_sdk_26_02_00_06_STS-windows-x64-installer.exe |
| 6 | TI System Configuration Tool | 1.29.1 | https://dr-download.ti.com/software-development/ide-configuration-compiler-or-debugger/MD-nsUM6f7Vvb/1.29.1.4896/sysconfig-1.29.1_4896-setup.exe |
| 7 | MATLAB | R2024b to R2026b | https://www.mathworks.com/downloads |
| 8 | MinGW-w64 | 8.1+ (R2025b)<br>14.2+ (R2026a) | https://in.mathworks.com/matlabcentral/fileexchange/52848-matlab-support-for-mingw-w64-c-c-fortran-compiler |

**Note:** SysConfig/Syscfg will be used as an alias for TI System Configuration Tool in documentation.

### Installation Steps:

1. **Install Prerequisites:**

   **Code Composer Studio 21.1.0:**
   - Download CCS_21.1.0.00012_win.zip from the link in the table above
   - Extract and run the CCS setup executable from the zip
   - Use Installation Directory: `C:\ti\ccs2110`
   - Select Components: 'AM13x Arm-based microcontrollers'
   - Complete installation (approx. 10 mins)

   **AM13E2X SDK:**
   - Download the AM13E2X SDK 26.02.00.06 installer (`am13e2x_sdk_26_02_00_06_STS-windows-x64-installer.exe`) from the link in the table above
   - Run installer with Installation Directory: `C:\ti`
   - Complete installation (approx. 5 mins)

   **TI System Configuration Tool:**
   - Download `sysconfig-1.29.1_4896-setup.exe` from the link in the table above
   - Run installer with Installation Directory: `C:\ti`

   **MATLAB/Simulink:**
   - Install R2024b to R2026b with: MATLAB Coder, Simulink Coder, Embedded Coder
   - Optional: Motor Control Blockset, Simscape, Simscape Electrical
   - Required: MinGW-w64 (for MEX compiler and make utility)

2. **Download HSP Package:**

   Choose one of the following methods:

   **Method 1: Download from GitHub**
   - Search 'am13x-hsp' on GitHub
   - Click on the repository under Texas Instruments' official account
   - Go to **Releases** and download the zip file
   - Alternatively, clone the repo or download zip of the main branch

   **Method 2: Direct Download from MathWorks File Exchange**
   - In your browser, search Embedded Coder Hardware Support Package for TI AM13x and click on the first MathWorks link
   - The link should look like, https://in.mathworks.com/matlabcentral/fileexchange/{random-digits}-embedded-coder-hardware-support-package-for-ti-am13x with a random number in the place of {random-digits} inside the link.
   - Click **Download**
   - Sign in using your MathWorks Account when prompted
   - Download the zip file

   **Method 3: Download via MATLAB Add-On Explorer**
   - Open MATLAB
   - Click **Add-Ons** → **Get Hardware Support Packages**
   - In the Add-On Explorer window, use the 'Search for add-ons' field to search for 'AM13x'
   - From the dropdown, choose 'Embedded Coder Support Hardware Support Package for TI AM13x'
   - The add-on page will open
   - Click **Add** → **Download Only**
     > **Important:** Do NOT use **Add** → **Add to MATLAB (Download and add to path)**
   - Sign in using your MathWorks Account when prompted
   - Download the zip file

   > **Note:** Depending on the download method, the folder name after extraction may vary. For consistency, we use `am13x-hsp-xxxxxxx` as the folder name in these instructions.

3. **Install HSP Package:**
   - Open MATLAB
   - Set **Preferences** → **MATLAB** → **Add-Ons** → **Installation Folder** to a path without spaces (e.g., `C:\workarea\AddOns`)
   - Extract the downloaded zip file to the installation folder (e.g., `C:\workarea\AddOns\am13x-hsp-xxxxxxx`)
   - In MATLAB, browse to the installed folder (e.g., `C:\workarea\AddOns\am13x-hsp-xxxxxxx`)
   - Run `hsp_am13x_setup` in the Command Window
   - A dialog box will prompt for paths of CCS, SDK, compiler, and SysConfig
   - Enter the paths or use the suggested defaults, then click **OK**
   - Verify the following logs appear in the Command Window:
     ```
     HSP AM13x setup...
     Path validation: Success!
     Active toolchains: TI ARM CLANG, IAR, GCC ARM
     Setup complete! To get started, explore the example models in the /examples/ folder.
     ```

   **Note:** The paths you provide will be stored in `hsp_am13x_config.json` for future use. For CLI-based setup without dialog prompts, use `hsp_am13x_setup_cli` with optional named parameters. See [`hsp_am13x_setup_cli.m`](hsp_am13x_setup_cli.m) for details.

### Uninstall:

Run `hsp_am13x_remove` from MATLAB command window, then delete installation folder.

## Using an AI coding agent

The package carries instructions for AI coding agents: [`AGENTS.md`](AGENTS.md) (entry point) and the skills in `.agents/skills/`. Point your agent at the package folder. Agents that read `AGENTS.md` pick it up on their own; other agents can be told to read it first.

- Give the agent a MATLAB. For the MATLAB MCP server, copy [`mcp.json.example`](mcp.json.example) to `.mcp.json` in your working folder and replace the executable path.
- The agent's MATLAB is a separate process from yours. It runs `am13x.agent.doctor` first and repairs its own session with `am13x.agent.refreshSession`.
- These functions also work without an agent: `am13x.agent.doctor`, `refreshSession`, `setupAuto`, `newModel`, `checkModel`, `captureSerial`.
- Maintainers: run `checkDocs` (folder `test`) before a release.

## Documentation
After downloading the package, click on TI_AM13X_HSP_USER_GUIDE.html file at the root level, or directly go to the doc\html\chapter_1_introduction\introduction_am13x.html path to open the detailed documentation. Chapter 10 of the user guide covers working with an AI coding agent.

### Build Configuration
- Default: TI ARM Clang Compiler AM13x | gmake
- Optional: IAR ARM Compiler AM13x | gmake
- Configurations: Faster Builds, Faster Runs, Debug, Specify

### Key Features

**System Configuration Tool (SysConfig):**
Every Simulink model requires linked `.syscfg` file for hardware initialization code generation.

**Connectivity:**
Serial interface for PIL and External Mode. Configure in model settings.

**Debug in CCS:**
Import generated code: File → Import Projects → Browse to `{example_name}_ert_rtw/CCS_Project`

**PIL:**
Show numerical equivalence and profile code execution.
More info: https://in.mathworks.com/help/ecoder/ug/about-sil-and-pil-simulations.html

**External Mode:**
Real-time parameter tuning and signal monitoring.
More info: https://in.mathworks.com/help/ecoder/ug/external-mode-simulations-for-parameter-tuning-and-signal-monitoring.html

## Licensing

Please refer to the LICENSE file included with this package.

## Contributions

Please refer to the CONTRIBUTING file included with this package.

---
## Developer Resources
[TI E2E™ design support forums](https://e2e.ti.com) | [Learn about software development at TI](https://www.ti.com/design-development/software-development.html) | [Training Academies](https://www.ti.com/design-development/ti-developer-zone.html#ti-developer-zone-tab-1) | [TI Developer Zone](https://dev.ti.com/)