import test from 'node:test';
import assert from 'node:assert/strict';
import { documentFiles, fileTypeLabel, isReadable, opensInBrowser } from './documentFile.js';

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

test('PDF, text and CSV files can be read on the page of the document', () => {
  assert.equal(isReadable({ content_type: 'application/pdf' }), true);
  assert.equal(isReadable({ content_type: 'text/csv' }), true);
  assert.equal(isReadable({ content_type: 'application/msword' }), false);
});

test('only files of the supported types are taken from a folder, whatever the case of the extension', () => {
  const names = ['lease.PDF', 'table.csv', 'letter.docx', 'video.mp4', 'archive.zip', 'pdf'];

  assert.deepEqual(names.filter((name) => documentFiles.isAccepted({ file: { name } })), ['lease.PDF', 'table.csv', 'letter.docx']);
});

test('a file is sent with the folder it was in', () => {
  const form = new FormData();
  documentFiles.fill(form, { file: new Blob(['1']), path: 'Archive/1975/lease.pdf' }, 'lease.pdf');

  assert.equal(form.get('document[folder]'), 'Archive/1975');
  assert.equal(form.get('document[file]').name, 'lease.pdf');
});
