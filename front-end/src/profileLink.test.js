import test from 'node:test';
import assert from 'node:assert/strict';
import { profileLinkAction } from './profileLink.js';

const savedLinks = {
  instagram: ['https://www.instagram.com/anna_old/', 'https://www.instagram.com/anna/'],
  facebook: ['https://www.facebook.com/anna.petrova'],
  odnoklassniki: ['https://ok.ru/profile/100'],
};

test('a new link is added to the links of its own network', () => {
  assert.deepEqual(profileLinkAction({ link: 'https://www.instagram.com/anna_new/', savedLinks }),
    { network: 'instagram', action: 'add' });
  assert.deepEqual(profileLinkAction({ link: 'https://www.facebook.com/anna.new.page', savedLinks }),
    { network: 'facebook', action: 'add' });
  assert.deepEqual(profileLinkAction({ link: 'https://ok.ru/profile/200', savedLinks }),
    { network: 'odnoklassniki', action: 'add' });
});

test('pasting a saved link again, in any spelling, offers the photo without saving', () => {
  assert.deepEqual(profileLinkAction({ link: 'https://instagram.com/Anna?igsh=abc', savedLinks, pasted: true }),
    { network: 'instagram', action: 'askForPhoto' });
  assert.deepEqual(profileLinkAction({ link: 'https://www.facebook.com/Anna.Petrova?ref=1', savedLinks, pasted: true }),
    { network: 'facebook', action: 'askForPhoto' });
  assert.deepEqual(profileLinkAction({ link: 'https://m.ok.ru/profile/100?st=1', savedLinks, pasted: true }),
    { network: 'odnoklassniki', action: 'askForPhoto' });
  assert.deepEqual(profileLinkAction({ link: 'https://www.facebook.com/anna.petrova', savedLinks }),
    { network: 'facebook', action: 'none' });
});

test('a blank link is ignored and any other link is rejected', () => {
  assert.deepEqual(profileLinkAction({ link: ' ', savedLinks }), { action: 'none' });
  assert.deepEqual(profileLinkAction({ link: 'https://www.facebook.com/groups/12345', savedLinks }), { action: 'invalid' });
  assert.deepEqual(profileLinkAction({ link: 'https://example.com/olga', savedLinks }), { action: 'invalid' });
});
