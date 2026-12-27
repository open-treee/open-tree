import { test } from 'node:test';
import assert from 'node:assert/strict';
import { folderName, folderPath, mergeFiles, pickedFiles, transferredFiles } from './fileEntries.js';

const makeFile = (name, type = 'image/jpeg', webkitRelativePath = '') => ({ name, type, webkitRelativePath, size: 10, lastModified: 1 });
const fileItem = (name, type) => ({ name, isFile: true, file: (resolve) => resolve(makeFile(name, type)) });
const folderItem = (name, batches) => ({
  name,
  isFile: false,
  createReader: () => {
    const left = [...batches, []];
    return { readEntries: (resolve) => resolve(left.shift()) };
  },
});
const drop = (...entries) => transferredFiles({ items: entries.map((entry) => ({ webkitGetAsEntry: () => entry })) });

test('reads every photo of the dropped folders, their subfolders and separate files', async () => {
  const school = folderItem('Школа', [[fileItem('1.jpg')], [fileItem('2.jpg'), folderItem('1975', [[fileItem('3.png', 'image/png')]])]]);
  const files = await drop(school, folderItem('Свадьба', [[fileItem('1.jpg')]]), fileItem('портрет.jpg'));

  assert.deepEqual(files.map(({ path }) => path),
    ['Школа/1.jpg', 'Школа/2.jpg', 'Школа/1975/3.png', 'Свадьба/1.jpg', 'портрет.jpg']);
});

test('reads several pasted photos, with or without a file behind them, and leaves pasted text out', async () => {
  const items = [
    { webkitGetAsEntry: () => fileItem('1.jpg') },
    { webkitGetAsEntry: () => null, getAsFile: () => makeFile('image.png', 'image/png') },
    { webkitGetAsEntry: () => null, getAsFile: () => null },
  ];

  assert.deepEqual((await transferredFiles({ items })).map(({ path }) => path), ['1.jpg', 'image.png']);
});

test('keeps each file once, in the order of the names, without hidden files', () => {
  const picked = pickedFiles(['10.jpg', '2.jpg', '._2.jpg', '.DS_Store'].map((name) => makeFile(name, 'image/jpeg', `Школа/${name}`)));

  assert.deepEqual(mergeFiles(mergeFiles([], picked), picked).map(({ path }) => path), ['Школа/2.jpg', 'Школа/10.jpg']);
});

test('remembers the folder of each file', () => {
  const files = pickedFiles([makeFile('1.pdf', '', 'Archive/1975/1.pdf'), makeFile('2.pdf', '', 'Archive/2.pdf'), makeFile('3.pdf')]);

  assert.deepEqual(files.map(folderPath), ['Archive/1975', 'Archive', '']);
});

test('names an album after the folder, with letters joined the way people type them', () => {
  const files = pickedFiles([makeFile('1.jpg'), makeFile('2.jpg', 'image/jpeg', `${'Солнечное май'.normalize('NFD')}/2.jpg`)]);

  assert.equal(folderName(files), 'Солнечное май');
  assert.equal(folderName(pickedFiles([makeFile('1.jpg')])), undefined);
});
