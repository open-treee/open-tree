const requests = new Map();
let worker = null;

const settle = (id, { result, error }) => {
  const { resolve, reject } = requests.get(id);
  requests.delete(id);
  if (error) reject(new Error(error));
  else resolve(result);
};

const startWorker = () => {
  const started = new Worker(new URL('./faceWorker.js', import.meta.url), { type: 'module' });
  started.onmessage = ({ data: { id, ...answer } }) => settle(id, answer);
  started.onerror = ({ message }) => {
    started.terminate();
    worker = null;
    [...requests.keys()].forEach((id) => settle(id, { error: message || 'Face recognition did not start' }));
  };
  return started;
};

export const photoFacesInWorker = (blob) => new Promise((resolve, reject) => {
  worker ??= startWorker();
  const id = crypto.randomUUID();
  requests.set(id, { resolve, reject });
  worker.postMessage({ id, blob });
});
