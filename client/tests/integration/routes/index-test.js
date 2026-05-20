import { module, test } from 'qunit';
import { visit, find } from '@ember/test-helpers';
import { setupApplicationTest } from 'ember-qunit';

module('Integration | Route | index', function (hooks) {
  setupApplicationTest(hooks);

  test('visiting / loads the index page', async function (assert) {
    await visit('/');
    assert.dom().exists('The index page should render');
  });

  test('event title, time, and duration display correctly', async function (assert) {
    await visit('/');

    const eventItem = find('[data-test-event-item]');
    const titleElement = find('[data-test-event-title]');
    const timeElement = find('[data-test-event-time]');
    const durationElement = find('[data-test-event-duration]');

    assert.ok(titleElement, 'Event title element exists');
    assert.ok(
      titleElement?.textContent?.trim().length > 0,
      'Event title is not empty',
    );

    assert.ok(timeElement, 'Event start time element exists');
    assert.ok(
      timeElement?.textContent?.match(/\d{1,2}:\d{2}\s(?:AM|PM)/),
      'Start time is displayed in HH:MM AM/PM format',
    );

    assert.ok(durationElement, 'Event duration element exists');
    assert.ok(
      durationElement?.textContent?.length > 0,
      'Duration is not empty',
    );
    assert.ok(
      eventItem?.textContent?.includes('min'),
      'Duration unit is displayed',
    );
  });
});
