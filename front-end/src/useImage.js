import { useEffect, useState } from 'react';

const loading = { image: null, hasFailed: false };

export const useImage = (source) => {
  const [result, setResult] = useState(loading);

  useEffect(() => {
    let isCurrent = true;
    const objectUrl = source instanceof Blob ? URL.createObjectURL(source) : null;
    const image = new Image();
    image.crossOrigin = 'anonymous';
    image.onload = () => isCurrent && setResult({ image, hasFailed: false });
    image.onerror = () => isCurrent && setResult({ image: null, hasFailed: true });
    image.src = objectUrl ?? source;
    return () => {
      isCurrent = false;
      if (objectUrl) URL.revokeObjectURL(objectUrl);
    };
  }, [source]);

  return result;
};
