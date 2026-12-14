import http from 'k6/http';
import { check } from 'k6';

export const options = { vus: 20, duration: '4m' };

export default function () {
  // A random term that never matches forces a full table scan.
  const q = 'zzq' + Math.floor(Math.random() * 100000);
  const res = http.get(`${__ENV.SITE_URL}/?q=${q}`);
  check(res, { 'status is 200': (r) => r.status === 200 });
}
