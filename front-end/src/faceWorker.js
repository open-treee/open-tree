import { photoFacesFor } from './faceRecognition';

self.onmessage = async ({ data: { id, blob } }) => {
  try {
    self.postMessage({ id, result: await photoFacesFor(blob) });
  } catch (error) {
    self.postMessage({ id, error: error.message });
  }
};
