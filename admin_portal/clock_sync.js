'use strict';
// Older scripts may import this shim. Fix the OS clock; never patch JWT signing.
async function initAuthClockSync() {}
module.exports = { initAuthClockSync };
