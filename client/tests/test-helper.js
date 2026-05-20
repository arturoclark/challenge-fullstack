import Application from 'peek-client/app';
import config from 'peek-client/config/environment';
import * as QUnit from 'qunit';
import { setApplication } from '@ember/test-helpers';
import { setup } from 'qunit-dom';
import { start } from 'ember-qunit';

// Import test files
import 'peek-client/tests/integration/routes/index-test';

setApplication(Application.create(config.APP));

setup(QUnit.assert);

start();
