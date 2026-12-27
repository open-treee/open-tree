import test from 'node:test';
import assert from 'node:assert/strict';
import { faceDistance, facesToIndex, matchLabel, rankMatches } from './faceSearch.js';

test('measures the distance between two face fingerprints', () => {
  assert.equal(faceDistance([0, 0, 0], [3, 4, 0]), 5);
});

test('ranks close faces first and drops faces that are too far or unknown', () => {
  const faces = [
    { name: 'Far', descriptor: [1, 0] },
    { name: 'Possible', descriptor: [0.5, 0] },
    { name: 'Likely', descriptor: [0.1, 0] },
    { name: 'No face', descriptor: null },
  ];

  assert.deepEqual(rankMatches([0, 0], faces).map((face) => face.name), ['Likely', 'Possible']);
});

test('keeps only the requested number of matches', () => {
  const faces = [{ descriptor: [0.1] }, { descriptor: [0.2] }, { descriptor: [0.3] }];

  assert.equal(rankMatches([0], faces, 2).length, 2);
});

test('labels close faces as likely and the rest as possible', () => {
  assert.equal(matchLabel(0.3), 'Likely match');
  assert.equal(matchLabel(0.55), 'Possible match');
});

test('picks the photos that still need a fingerprint', () => {
  const faces = [{ name: 'Anna', indexed: true }, { name: 'Olga', indexed: false }];

  assert.deepEqual(facesToIndex(faces).map((face) => face.name), ['Olga']);
});
