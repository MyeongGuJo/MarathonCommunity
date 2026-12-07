import axios from "axios";
import NProgress from "nprogress";

const ssafyapi = axios.create({
    baseURL: '/api',
    timeout: 1000*3,
});


// 요청 인터셉터 설정
ssafyapi.interceptors.request.use(
  (config) => {
    NProgress.start();
    console.log('[요청]', config);
    return config;
  },
  (error) => {
    NProgress.done();
    console.error('[요청]', error);
    return Promise.reject(error);
  }
);
// 응답 인터셉터 설정
ssafyapi.interceptors.response.use(
  (response) => {
    NProgress.done();
    console.log('[응답]', response);
    return response;
  },
  async (error) => {
    NProgress.done();
    console.error('[응답 에러]', error);
    return Promise.reject(error);
  }
);

export {ssafyapi};
