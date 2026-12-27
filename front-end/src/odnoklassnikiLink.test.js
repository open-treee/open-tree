import test from 'node:test';
import assert from 'node:assert/strict';
import { odnoklassnikiProfileId } from './odnoklassnikiLink.js';

test('reads the number or the short name of an Odnoklassniki profile', () => {
  assert.equal(odnoklassnikiProfileId(' https://ok.ru/profile/500000000001?st._aid=1 '), '500000000001');
  assert.equal(odnoklassnikiProfileId('https://m.ok.ru/profile/500000000001/friends'), '500000000001');
  assert.equal(odnoklassnikiProfileId('http://www.odnoklassniki.ru/profile/500000000001'), '500000000001');
  assert.equal(odnoklassnikiProfileId('https://ok.ru/Anna.Petrova'), 'anna.petrova');
});

test('finds no Odnoklassniki profile in other links', () => {
  ['https://ok.ru/', 'https://ok.ru/profile', 'https://ok.ru/profile/anna', 'https://ok.ru/group/50000000000002',
    'https://ok.ru/video/123', 'https://example.com/profile/1', 'anna.petrova'].forEach((link) => {
    assert.equal(odnoklassnikiProfileId(link), '', link);
  });
});
