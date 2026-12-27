import { resumeFaceScan } from './faceScan';
import { photoFiles } from './photoFiles';
import { useFileUpload } from './useFileUpload';

export const usePhotoUpload = () => useFileUpload(photoFiles, resumeFaceScan);
