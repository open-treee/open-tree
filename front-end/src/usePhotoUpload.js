import { useEffect, useRef, useState } from 'react';
import axios from './axiosConfig';
import { resumeFaceScan } from './faceScan';
import { isPhoto, mergeFiles, transferredFiles } from './photoFiles';

const createdStatus = 201;
const invalidPhotoStatus = 422;
const textFields = 'input, textarea';
const nothingUploaded = { added: 0, repeated: 0, failures: [] };

export const usePhotoUpload = () => {
  const [files, setFiles] = useState([]);
  const [progress, setProgress] = useState(null);
  const [result, setResult] = useState(nothingUploaded);
  const [readError, setReadError] = useState('');
  const isStopped = useRef(false);
  const photos = files.filter(isPhoto);
  const isUploading = Boolean(progress);

  const add = (entries) => setFiles((current) => mergeFiles(current, entries));

  const addFrom = async (transfer) => {
    if (isUploading) return;

    setReadError('');
    try {
      add(await transferredFiles(transfer));
    } catch {
      setReadError('Could not read this folder. Try choosing it with the button.');
    }
  };

  const drop = (event) => {
    event.preventDefault();
    addFrom(event.dataTransfer);
  };

  useEffect(() => {
    const paste = (event) => {
      const { clipboardData } = event;
      const isText = event.target.closest(textFields) && clipboardData.getData('text/plain');
      if (isText || event.defaultPrevented) return;

      event.preventDefault();
      if (clipboardData.files.length) addFrom(clipboardData);
      else if (!isUploading) setReadError('There are no photos in the clipboard. Copy a photo and paste it again.');
    };
    document.addEventListener('paste', paste);
    return () => document.removeEventListener('paste', paste);
  });

  const upload = async (path) => {
    const uploaded = new Set();
    const totals = { ...result, failures: [] };
    isStopped.current = false;
    for (const [index, photo] of photos.entries()) {
      if (isStopped.current) break;

      setProgress({ current: index + 1, total: photos.length });
      const form = new FormData();
      form.set('photo', photo.file, photo.file.name.normalize('NFC'));
      try {
        const { status } = await axios.post(path, form);
        uploaded.add(photo);
        totals[status === createdStatus ? 'added' : 'repeated'] += 1;
      } catch ({ response }) {
        totals.failures.push({ path: photo.path, error: response?.data?.error || 'Could not upload. Check the connection and try again.' });
        if (response?.status !== invalidPhotoStatus) break;
      }
    }
    setFiles((current) => current.filter((entry) => isPhoto(entry) && !uploaded.has(entry)));
    setResult(totals);
    setProgress(null);
    resumeFaceScan();
    return uploaded.size === photos.length;
  };

  return {
    files,
    photos,
    skipped: files.length - photos.length,
    progress,
    result,
    readError,
    isUploading,
    add,
    clear: () => setFiles([]),
    stop: () => { isStopped.current = true; },
    upload,
    dropTarget: { onDragOver: (event) => event.preventDefault(), onDrop: drop },
  };
};
