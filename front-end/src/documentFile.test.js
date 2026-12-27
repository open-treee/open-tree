import test from 'node:test';
import assert from 'node:assert/strict';
import { fileTypeLabel, opensInBrowser } from './documentFile.js';

test('the badge shows the extension of the file', () => {
  assert.equal(fileTypeLabel({ filename: 'birth.certificate.pdf' }), 'PDF');
  assert.equal(fileTypeLabel({ filename: 'children.xlsx' }), 'XLSX');
  assert.equal(fileTypeLabel({ filename: 'letter' }), 'FILE');
  assert.equal(fileTypeLabel({ filename: 'letter.from grandmother' }), 'FILE');
});

test('photos and PDF files open in the browser, the rest are downloaded', () => {
  assert.equal(opensInBrowser({ content_type: 'image/webp' }), true);
  assert.equal(opensInBrowser({ content_type: 'application/pdf' }), true);
  assert.equal(opensInBrowser({ content_type: 'text/csv' }), false);
});
