/********************************************************************
* Copyright (C) 2026 Texas Instruments Incorporated.
*
*  Redistribution and use in source and binary forms, with or without
*  modification, are permitted provided that the following conditions
*  are met:
*
*    Redistributions of source code must retain the above copyright
*    notice, this list of conditions and the following disclaimer.
*
*    Redistributions in binary form must reproduce the above copyright
*    notice, this list of conditions and the following disclaimer in the
*    documentation and/or other materials provided with the
*    distribution.
*
*    Neither the name of Texas Instruments Incorporated nor the names of
*    its contributors may be used to endorse or promote products derived
*    from this software without specific prior written permission.
*
*  THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS
*  "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT
*  LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR
*  A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT
*  OWNER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL,
*  SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT
*  LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE,
*  DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY
*  THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
*  (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
*  OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
*
*/

#ifndef AM13X_MAIN_H
#define AM13X_MAIN_H

#include <stdint.h>

/* The build adds one AM13X_SERIES_<series> define (am13x.internal.seriesInfo).
 * Add an #elif here for each new device series. */
#if defined(AM13X_SERIES_AM13E232X)
#include <device/am13e232x/include/hw/soc.h>
#include <driverlib/am13e232x/dl_common.h>
#elif defined(AM13X_SERIES_AM13E230X)
#include <device/am13e230x/include/hw/soc.h>
#include <driverlib/am13e230x/dl_common.h>
#else
#error "No AM13x device series selected. Define AM13X_SERIES_AM13E230X or AM13X_SERIES_AM13E232X."
#endif

/* SDK includes */
#include "device.h"
/* SysConfig generated include */
#include "ti_sdk_dl_config.h"
/* HAL available in sdk 26.02 and above */
#include "ti_sdk_hal_config.h"


void TickConfig(float modelBaseRate, float systemClock);

/*Add required includes and prototypes in the future*/

#endif /* AM13X_MAIN_H */
