import { test } from 'node:test';
import assert from 'node:assert/strict';
import axios from './axiosConfig.js';

test('sends the CSRF token from the last answer with writes only', async () => {
  const sent = [];
  axios.defaults.adapter = async (config) => {
    sent.push({ method: config.method, token: config.headers.get('X-CSRF-Token') });
    return { data: {}, status: 200, statusText: 'OK', headers: { 'x-csrf-token': 'fresh' }, config };
  };

  await axios.get('/api/session');
  await axios.get('/api/people');
  await axios.patch('/api/people/1', {});

  assert.deepEqual(sent, [
    { method: 'get', token: undefined },
    { method: 'get', token: undefined },
    { method: 'patch', token: 'fresh' },
  ]);
});
