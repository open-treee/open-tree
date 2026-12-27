import axios from './axiosConfig';
import { photoFacesInWorker } from './faceWorkerClient';
import { facePayload } from './photoFrames';

const missingStatuses = new Set([404, 410]);

const photoBlob = async (url) => {
  const response = await fetch(url);
  if (response.ok) return response.blob();
  if (missingStatuses.has(response.status)) return null;
  throw new Error(`Could not load the photo (${response.status})`);
};

const isImage = async (blob) => {
  try {
    (await createImageBitmap(blob)).close();
    return true;
  } catch {
    return false;
  }
};

const facesPath = (photoId) => `/api/photos/${photoId}/faces`;

export const loadFaces = async (photoId) => (await axios.get(facesPath(photoId))).data;

export const readFaces = async ({ id, image_url: imageUrl }) => {
  const blob = await photoBlob(imageUrl);
  const faces = blob && await isImage(blob) ? facePayload(await photoFacesInWorker(blob)) : [];
  return (await axios.post(facesPath(id), { faces })).data;
};
