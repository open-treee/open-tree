import { useEffect, useRef, useState } from 'react';
import axios from './axiosConfig';
import { mergeFiles, transferredFiles } from './fileEntries';

const createdStatus = 201;
const invalidFileStatus = 422;
const textFields = 'input, textarea';
const nothingUploaded = { added: 0, repeated: 0, failures: [] };

export const useFileUpload = (kind, onFinished) => {
  const [files, setFiles] = useState([]);
  const [progress, setProgress] = useState(null);
  const [result, setResult] = useState(nothingUploaded);
  const [readError, setReadError] = useState('');
  const isStopped = useRef(false);
  const accepted = files.filter(kind.isAccepted);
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
      else if (!isUploading) setReadError(`There are no ${kind.plural} in the clipboard. Copy them and paste again.`);
    };
    document.addEventListener('paste', paste);
    return () => document.removeEventListener('paste', paste);
  });

  const upload = async (path) => {
    const uploaded = new Set();
    const totals = { ...result, failures: [] };
    isStopped.current = false;
    for (const [index, entry] of accepted.entries()) {
      if (isStopped.current) break;

      setProgress({ current: index + 1, total: accepted.length });
      const form = new FormData();
      kind.fill(form, entry, entry.file.name.normalize('NFC'));
      try {
        const { status } = await axios.post(path, form);
        uploaded.add(entry);
        totals[status === createdStatus ? 'added' : 'repeated'] += 1;
      } catch ({ response }) {
        totals.failures.push({ path: entry.path, error: response?.data?.error || 'Could not upload. Check the connection and try again.' });
        if (response?.status !== invalidFileStatus) break;
      }
    }
    setFiles((current) => current.filter((entry) => kind.isAccepted(entry) && !uploaded.has(entry)));
    setResult(totals);
    setProgress(null);
    onFinished?.();
    return uploaded.size === accepted.length;
  };

  return {
    kind,
    accepted,
    skipped: files.length - accepted.length,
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
