import axios from './axiosConfig';
import { faceDescriptorFor } from './faceRecognition';
import { facesToIndex } from './faceSearch';

const FACE_CONFLICT_STATUS = 409;
const FIRST_INDEX = 0;
const NEXT_INDEX = 1;

export const indexPersonFaces = async (faces, onProgress = () => {}) => {
  const pending = facesToIndex(faces);
  onProgress({ done: FIRST_INDEX, total: pending.length });
  for (const [index, face] of pending.entries()) {
    try {
      const response = await fetch(face.avatar_url);
      if (response.ok) {
        const descriptor = await faceDescriptorFor(await response.blob());
        await axios.put(`/api/people/${face.person_id}/face`, {
          face: { avatar_checksum: face.avatar_checksum, descriptor },
        });
        face.descriptor = descriptor;
        face.indexed = true;
      }
    } catch (indexError) {
      if (indexError.response?.status !== FACE_CONFLICT_STATUS) {
        console.warn(`Could not read the photo of ${face.name}`, indexError);
      }
    }
    onProgress({ done: index + NEXT_INDEX, total: pending.length });
  }
  return faces;
};
