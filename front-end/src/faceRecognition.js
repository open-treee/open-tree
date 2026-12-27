const modelsUrl = '/face-models';
const minDetectionConfidence = 0.5;
const minBoxConfidence = 0.3;
const minFaceSize = 40;
const singleFace = 1;
const emptySide = 1;

let faceApiPromise = null;
let ageGenderPromise = null;

const workerEnvironment = () => ({
  Canvas: OffscreenCanvas,
  CanvasRenderingContext2D: OffscreenCanvasRenderingContext2D,
  Image: class {},
  Video: class {},
  ImageData,
  createCanvasElement: () => new OffscreenCanvas(emptySide, emptySide),
  fetch: fetch.bind(globalThis),
});

const loadFaceApi = (modelsBaseUrl) => {
  faceApiPromise ??= (async () => {
    const faceApi = await import('@vladmandic/face-api');
    if (typeof document === 'undefined') faceApi.env.setEnv(workerEnvironment());
    await faceApi.tf.ready();
    await Promise.all([
      faceApi.nets.ssdMobilenetv1.loadFromUri(modelsBaseUrl),
      faceApi.nets.faceLandmark68Net.loadFromUri(modelsBaseUrl),
      faceApi.nets.faceRecognitionNet.loadFromUri(modelsBaseUrl),
    ]);
    return faceApi;
  })();
  return faceApiPromise;
};

const loadAgeGender = (modelsBaseUrl) => {
  ageGenderPromise ??= loadFaceApi(modelsBaseUrl).then(async (faceApi) => {
    await faceApi.nets.ageGenderNet.loadFromUri(modelsBaseUrl);
    return faceApi;
  });
  return ageGenderPromise;
};

const canvasFrom = async (faceApi, blob) => {
  const bitmap = await createImageBitmap(blob);
  const canvas = faceApi.env.getEnv().createCanvasElement();
  canvas.width = bitmap.width;
  canvas.height = bitmap.height;
  canvas.getContext('2d', { willReadFrequently: true }).drawImage(bitmap, 0, 0);
  bitmap.close();
  return canvas;
};

const boxArea = (detection) => detection.detection.box.width * detection.detection.box.height;

const isClearFace = (detection) => (
  Math.min(detection.detection.box.width, detection.detection.box.height) >= minFaceSize
);

export const faceDescriptorFor = async (blob, modelsBaseUrl = modelsUrl) => {
  const faceApi = await loadFaceApi(modelsBaseUrl);
  const canvas = await canvasFrom(faceApi, blob);
  const detections = (await faceApi
    .detectAllFaces(canvas, new faceApi.SsdMobilenetv1Options({ minConfidence: minDetectionConfidence }))
    .withFaceLandmarks()
    .withFaceDescriptors()).filter(isClearFace);
  if (!detections.length) {
    return null;
  }
  const largest = detections.reduce((best, detection) => (boxArea(detection) > boxArea(best) ? detection : best));
  return Array.from(largest.descriptor);
};

export const faceGenderFor = async (blob, modelsBaseUrl = modelsUrl) => {
  const faceApi = await loadAgeGender(modelsBaseUrl);
  const canvas = await canvasFrom(faceApi, blob);
  const detections = (await faceApi
    .detectAllFaces(canvas, new faceApi.SsdMobilenetv1Options({ minConfidence: minDetectionConfidence }))
    .withFaceLandmarks()
    .withAgeAndGender()).filter(isClearFace);
  if (detections.length !== singleFace) {
    return null;
  }
  const [{ gender, genderProbability }] = detections;
  return { gender, probability: genderProbability };
};

export const photoFacesFor = async (blob) => {
  const faceApi = await loadFaceApi(modelsUrl);
  const canvas = await canvasFrom(faceApi, blob);
  const detections = await faceApi
    .detectAllFaces(canvas, new faceApi.SsdMobilenetv1Options({ minConfidence: minBoxConfidence }))
    .withFaceLandmarks()
    .withFaceDescriptors();
  return {
    width: canvas.width,
    height: canvas.height,
    faces: detections.map(({ detection, descriptor }) => ({
      box: { x: detection.box.x, y: detection.box.y, width: detection.box.width, height: detection.box.height },
      descriptor: Array.from(descriptor),
    })),
  };
};
