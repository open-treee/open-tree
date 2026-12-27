import axios from 'axios';

const axiosInstance = axios.create({ baseURL: '/' });
const readOnlyMethods = new Set(['get', 'head', 'options']);
let csrfToken = null;

// Rails sends a CSRF token with GET /api/session and with sign-in; every write sends the latest one back.
axiosInstance.interceptors.response.use((response) => {
  csrfToken = response.headers?.['x-csrf-token'] || csrfToken;
  return response;
});

axiosInstance.interceptors.request.use((config) => {
  if (csrfToken && !readOnlyMethods.has(config.method)) {
    config.headers.set('X-CSRF-Token', csrfToken);
  }
  return config;
});

export default axiosInstance;
