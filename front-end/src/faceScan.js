import { useSyncExternalStore } from 'react';
import axios from './axiosConfig';
import { readFaces } from './photoFaces';

const storageKey = 'heritage-face-scan';
const lockName = 'heritage-face-scan';
const isOnValue = 'on';
const maxFailuresInRow = 3;
const oneFailure = 1;
const failurePause = 3000;
const onePhoto = 1;

const listeners = new Set();
let state = { isOn: localStorage.getItem(storageKey) === isOnValue, isReading: false, counts: null, error: '' };
let running = null;

const change = (changes) => {
  state = { ...state, ...changes };
  listeners.forEach((listener) => listener());
};

const pause = (time) => new Promise((resolve) => { setTimeout(resolve, time); });

const loadUnread = async () => {
  const { data: { photos, ...counts } } = await axios.get('/api/unread_photos');
  change({ counts });
  return photos;
};

const photoWasRead = ({ total, unread, unread_in_albums: inAlbums }) => ({
  total, unread: unread - onePhoto, unread_in_albums: Math.max(inAlbums - onePhoto, 0),
});

const readUnread = async (signal) => {
  let failures = 0;
  while (!signal.aborted) {
    try {
      const photos = await loadUnread();
      if (!photos.length) return;

      for (const photo of photos) {
        if (signal.aborted) return;
        await readFaces(photo);
        failures = 0;
        change({ counts: photoWasRead(state.counts) });
      }
    } catch (error) {
      failures += oneFailure;
      if (failures >= maxFailuresInRow) throw error;
      await pause(failurePause);
    }
  }
};

const turnOff = (error = '') => {
  running?.abort();
  running = null;
  change({ isOn: false, isReading: false, error });
};

const run = async () => {
  if (running) return;

  const controller = new AbortController();
  running = controller;
  change({ isOn: true, error: '' });
  try {
    await navigator.locks.request(lockName, { signal: controller.signal }, async () => {
      change({ isReading: true });
      await readUnread(controller.signal);
    });
  } catch (error) {
    if (!controller.signal.aborted) {
      console.warn('Could not read the faces', error);
      localStorage.removeItem(storageKey);
      turnOff('Reading stopped because photos could not be read. Try again.');
    }
  } finally {
    if (running === controller) {
      running = null;
      change({ isReading: false });
    }
  }
};

export const startFaceScan = () => {
  localStorage.setItem(storageKey, isOnValue);
  run();
};

export const stopFaceScan = () => {
  localStorage.removeItem(storageKey);
  turnOff();
};

export const resumeFaceScan = () => {
  if (state.isOn) run();
};

export const refreshFaceScan = () => {
  if (!state.isReading) loadUnread().catch(() => {});
};

window.addEventListener('storage', ({ key, newValue }) => {
  if (key !== storageKey) return;
  if (newValue === isOnValue) run();
  else turnOff();
});

const subscribe = (listener) => {
  listeners.add(listener);
  return () => listeners.delete(listener);
};

export const useFaceScan = () => useSyncExternalStore(subscribe, () => state);
