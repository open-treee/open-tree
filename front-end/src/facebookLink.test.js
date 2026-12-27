import test from 'node:test';
import assert from 'node:assert/strict';
import { facebookProfileId } from './facebookLink.js';

test('reads the profile of a Facebook link, ignoring case and what follows it', () => {
  assert.equal(facebookProfileId(' https://www.facebook.com/Kolya.Petrov.10203?__cft__[0]=AZW '), 'kolya.petrov.10203');
  assert.equal(facebookProfileId('https://facebook.com/kolya.petrov.10203/friends'), 'kolya.petrov.10203');
  assert.equal(facebookProfileId('https://www.facebook.com/profile.php?id=100012345678&sk=friends'), '100012345678');
  assert.equal(facebookProfileId('https://www.facebook.com/people/James-Smithson/pfbid02ab/'), 'pfbid02ab');
});

test('finds no profile in other links and plain text', () => {
  assert.equal(facebookProfileId('https://www.facebook.com/groups/12345'), '');
  assert.equal(facebookProfileId('https://www.facebook.com/me'), '');
  assert.equal(facebookProfileId('http://www.facebook.com/kolya.petrov.10203'), '');
  assert.equal(facebookProfileId('https://example.com/kolya.petrov.10203'), '');
  assert.equal(facebookProfileId('kolya.petrov.10203'), '');
});
