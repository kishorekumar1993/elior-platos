import axios from 'axios';

export const API_BASE_URL = import.meta.env.VITE_API_URL || 'https://elior-platos.onrender.com';

const api = axios.create({
  baseURL: `${API_BASE_URL}/api`,
  headers: {
    'Content-Type': 'application/json',
  },
});

api.interceptors.request.use((config) => {
  const token = localStorage.getItem('elior_admin_token');
  if (token) {
    config.headers.Authorization = `Bearer ${token}`;
  }
  return config;
});

api.interceptors.response.use(
  (res) => res,
  (err) => {
    if (err.response?.status === 401) {
      localStorage.removeItem('elior_admin_token');
      localStorage.removeItem('elior_admin_user');
    }
    return Promise.reject(err);
  }
);

export default api;
