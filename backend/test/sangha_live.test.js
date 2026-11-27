process.env.SANGHA_TEST_PROJECT = 'demo-sangha-live';
'use strict';
// The same allow/deny tests must also protect the live compatibility rules.
process.env.SANGHA_RULES_FILE = require.resolve('../firestore.sangha-live.rules');
require('./sangha.test');
