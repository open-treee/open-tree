import { useCallback, useEffect, useState } from 'react';
import { loadFaces, readFaces } from './photoFaces';

const readingDelay = 400;
const nothingFound = { photoId: null, read: false, faces: [], suggestions: [] };

export const usePhotoFaces = (photo) => {
  const [found, setFound] = useState(nothingFound);
  const [reload, setReload] = useState(false);
  const { id, image_url: imageUrl } = photo;
  const signedFaces = photo.tags.map((tag) => [tag.id, tag.name, tag.person?.id].join()).join(';');

  useEffect(() => {
    let isCurrent = true;
    let timer;
    const show = (data) => isCurrent && setFound({ ...data, photoId: id });
    const ignore = (error) => console.warn('Could not look for faces on the photo', error);

    loadFaces(id).then((data) => {
      show(data);
      if (isCurrent && !data.read) {
        timer = setTimeout(() => readFaces({ id, image_url: imageUrl }).then(show).catch(ignore), readingDelay);
      }
    }).catch(ignore);
    return () => {
      isCurrent = false;
      clearTimeout(timer);
    };
  }, [id, imageUrl, signedFaces, reload]);

  return {
    ...(found.photoId === id ? found : nothingFound),
    reloadFaces: useCallback(() => setReload((current) => !current), []),
  };
};
